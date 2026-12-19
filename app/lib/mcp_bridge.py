"""Connect Claude to the dbt and dbt Charts MCP servers for the Chat page.

Every dbt `show` call passes through `check_show` before reaching the warehouse. Write safety also
depends on the tool allowlist (DBT_MCP_ENABLE_TOOLS) and read-only transactions (PGOPTIONS).
"""

import asyncio
from contextlib import AsyncExitStack
from pathlib import Path
import re
import shutil

import anthropic
from mcp import ClientSession, StdioServerParameters
from mcp.client.stdio import stdio_client
import sqlglot
from sqlglot import exp

# --- Paths ---
REPO_ROOT = Path(__file__).resolve().parents[2]
WAREHOUSE = REPO_ROOT / "ecom_warehouse"
ENV_FILE = REPO_ROOT / ".env"
SERVER_LOG = REPO_ROOT / "logs" / "mcp_servers.log"
READ_ONLY_PGOPTIONS = "-c default_transaction_read_only=on"

DBT_SERVER = StdioServerParameters(
    command=shutil.which("uvx"),
    args=[
        "--env-file",
        str(ENV_FILE),
        "dbt-mcp@2.10.4"
    ],
    env={
        "DBT_PROJECT_DIR": str(WAREHOUSE),
        "DBT_PROFILES_DIR": str(WAREHOUSE),
        "DBT_PATH": f"{REPO_ROOT}/.venv/bin/dbt",
        "DBT_TARGET_PATH": f"{WAREHOUSE}/target/mcp",
        "DBT_TARGET": "reader",
        "DBT_CLI_TIMEOUT": "120",
        "DBT_MCP_ENABLE_TOOLS": "list,parse,compile,show,get_lineage_dev,get_node_details_dev",
        "PGOPTIONS": READ_ONLY_PGOPTIONS
    }
)

DCT_SERVER = StdioServerParameters(
    command=shutil.which("uv"),
    args=[
        "run",
        "--project",
        str(REPO_ROOT),
        "--env-file",
        str(ENV_FILE),
        "dct",
        "mcp",
        "serve",
        "--project-dir",
        str(WAREHOUSE)
    ],
    env={
        "DBT_TARGET": "reader",
        "DBT_PROFILES_DIR": str(WAREHOUSE),
        "PGOPTIONS": READ_ONLY_PGOPTIONS
    }
)

# --- AI Service Details ---
MODEL = "claude-opus-5-5"
MAX_TURNS = 10
FALLBACK_BETA = "server-side-fallback-2026-07-01"
SYSTEM = ("You are a helpful assistant that helps users with their data exploration tasks. "
          "You have access to a Postgres data warehouse that was built using dbt, based on the Chinook dataset. "
          "The agg_ tables in the gold layer are pre-aggregated tables that can be used to speed up queries. "
          "You should access the database using only read-only queries. "
          "You have access to the tools made available by the dbt tools mcp and the dct mcp. "
          "dbt tools is used for exploring models, lineage, and ad-hoc SQL queries. "
          "dct tools (dbt charts) is used for the project's chart boards and their saved queries. "
          "The dct server has no query-result cache, so never use {{ queries.<name>.cache }}; to reuse a board's "
          "query in execute_sql, use {{ queries.<name> }}, which runs it fresh. "
          "When using dct tools, don't share localhost preview links, and point users to the Charts page in the app instead. "
          "When writing queries refer to tables using the dbt reference pattern, for example: {{ ref('dim_tracks') }}"
          )

# --- Query Guard Details ---
MAX_SHOW_LIMIT = 500
WRITE_NODES = (exp.Delete, exp.Insert, exp.Update, exp.Merge, exp.Drop, exp.Create, exp.Alter, exp.Command)


def check_show(tool_input: dict) -> tuple[dict, str | None]:
    """Ensure that write queries for the AI do not reach the warehouse.

    Return (safe input, None) or (input, reason) when the SQL is rejected.
    """
    sql = re.sub(r"\{\{.*?\}\}", "jinja_ref", tool_input.get("sql_query", ""), flags=re.DOTALL)
    try:
        statements = [s for s in sqlglot.parse(sql, read="postgres") if s is not None]
    except sqlglot.errors.ParseError:
        return tool_input, "Could not parse the SQL. Send one plain select statement, with tables written as {{ ref('model') }}."

    if len(statements) != 1:
        return tool_input, "Send exactly one SQL statement per show call; split multiple queries into separate calls."

    statement = statements[0]
    if not isinstance(statement, exp.Query):
        return tool_input, "Only read queries (select, with ... select, union) are permitted."

    if any(isinstance(node, WRITE_NODES) for node in statement.walk()):
        return tool_input, "The SQL query must not contain write operations."

    limit = tool_input.get("limit")
    if not isinstance(limit, int) or limit < 1 or limit > MAX_SHOW_LIMIT:
        limit = MAX_SHOW_LIMIT
    safe = {**tool_input, "limit": limit}

    return safe, None


async def ask(history: list[dict]) -> tuple[str, list[dict]]:
    """Answer the last user message in `history`, using the MCP tools. Return (answer, tool log).

    `history` is [{"role": "user" | "assistant", "content": str}, ...], ending with the new question.
    """
    client = anthropic.AsyncAnthropic()
    async with AsyncExitStack() as stack:
        SERVER_LOG.parent.mkdir(exist_ok=True)
        errlog = stack.enter_context(open(SERVER_LOG, "a", encoding="utf-8"))

        dbt_read, dbt_write = await stack.enter_async_context(stdio_client(DBT_SERVER, errlog=errlog))
        dct_read, dct_write = await stack.enter_async_context(stdio_client(DCT_SERVER, errlog=errlog))

        dbt_session = await stack.enter_async_context(ClientSession(dbt_read, dbt_write))
        dct_session = await stack.enter_async_context(ClientSession(dct_read, dct_write))
        await dbt_session.initialize()
        await dct_session.initialize()

        sessions = {}
        tools = []
        for session in (dbt_session, dct_session):
            for tool in (await session.list_tools()).tools:
                sessions[tool.name] = session
                tools.append(
                    {"name": tool.name, "description": tool.description, "input_schema": tool.inputSchema}
                )

        messages = list(history)
        log = []

        for _ in range(MAX_TURNS):
            response = await client.beta.messages.create(
                model=MODEL,
                max_tokens=16000,
                output_config={"effort": "medium"},
                system=SYSTEM,
                tools=tools,
                messages=messages,
                betas=[FALLBACK_BETA],
                fallbacks="default"
            )
            messages.append({"role": "assistant", "content": response.content})

            if response.stop_reason == "refusal":
                return "I can't help with that one. Try rephrasing, or ask about the warehouse's data, models or boards.", log

            if response.stop_reason != "tool_use":
                answer = "\n".join(block.text for block in response.content if block.type == "text")
                return answer, log

            tool_results = []
            for block in response.content:
                if block.type != "tool_use":
                    continue

                tool_input = block.input
                if block.name == "show":
                    tool_input, reason = check_show(block.input)
                    if reason:
                        log.append({"tool": block.name, "input": block.input, "result": reason})
                        tool_results.append({
                            "type": "tool_result",
                            "tool_use_id": block.id,
                            "content": reason,
                            "is_error": True,
                        })
                        continue

                session = sessions[block.name]
                result = await session.call_tool(block.name, tool_input)
                text = "\n".join(item.text for item in result.content if item.type == "text")
                log.append({"tool": block.name, "input": block.input, "ran": tool_input, "result": text})
                tool_results.append({
                    "type": "tool_result",
                    "tool_use_id": block.id,
                    "content": text,
                })
            messages.append({"role": "user", "content": tool_results})
        return f"I couldn't finish within {MAX_TURNS} tool rounds. Try a narrower question.", log


def run_chat(history: list[dict]) -> tuple[str, list[dict]]:
    """Run `ask` from synchronous code such as a Streamlit page."""
    return asyncio.run(ask(history))