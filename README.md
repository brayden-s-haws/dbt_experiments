# dbt Experiments

#### Current status: Complete

___

### Personal Progress

- **What I learned:** This project had a good mix of learning new things and reinforcing some concepts that I was aware of but hadn't worked with deeply before. I had the opportunity to learn: how 
  to write code using dbt standards, how to model a medallion architecture, how to use macros in dbt for efficient code reuse and ensuring consistency, and how to integrate dbt with other tools 
  like dbt Charts, the dbt and dbt Charts MCP servers, and Streamlit.
- **What I wish I had done differently:** I wish I had picked a dataset that I was more invested in. I used the Chinook dataset because it is relatively ubiquitous and easy to understand. But I 
  would have liked to use a dataset that I was more familiar with and had a deeper understanding of, where I would have been driven to build more interesting models and aggregates.
- **What I am most proud of:** Using dbt's macros to automate the writing of the bronze layer. The source data is all stored in columns with camelCase naming, and in our data warehouse we wanted 
  everything to be snake_case. In the bronze layer you do not want to rename things, and Postgres lowercases any column name you don't quote, so writing each bronze model by hand meant wrapping 
  every column in quotes across 11 tables, which would have been extremely tedious. Instead, I wrote a macro that reads each table's columns from the source YAML and writes the quoted list for 
  me, which made building the bronze layer as simple as pointing the macro at each table in the source. Reading the YAML also makes it the contract: a new upstream column is ignored, and a 
  dropped one makes bronze fail loudly instead of quietly flowing into silver.
- **What I want to learn next:** I want to continue learning more about the data modeling principles I learned here, and integrate them into my personal projects and my projects at work.

___

## Description

I've been a fan of dbt for a while. I used it at a previous job and have since used it on a few side projects. In my opinion it is one of the most well-made projects out there. They recently 
introduced a new [charts library](https://docs.dbtcharts.com), and also have MCP servers for the core library and the charts. I wanted to give both of these a try and see how they compare to 
other charting libraries and MCP servers I have worked with. To do this I tried to follow dbt's standards as closely as I could.

To that end I started out by revisiting the basics of dbt using this excellent [tutorial project](https://github.com/dwickyfp/tutorial-dbt-from-zero). Once I had done that I used the same patterns 
to build out a medallion architecture warehouse using dbt and the [Chinook dataset](https://github.com/lerocha/chinook-database). I used many of dbt's tools including Jinja macros and custom tests 
to make the project as robust as possible. Once the warehouse was in place, I integrated dbt Charts and built a few sample dashboards. I also built a chatbot that can inspect the project and 
database using the dbt and dbt Charts MCP servers. All of these are incorporated into a lightweight Streamlit app which makes it easy for others to explore the project.

<p align="center">
  <img src="docs/images/app_home.png" alt="Home page of the Streamlit app showing the latest dbt build results" width="800">
</p>

What it does:

- **Medallion warehouse:** 11 bronze views that mirror the source, 13 silver models that clean and conform it, and 12
  gold tables (6 core dimensions and facts, 6 aggregates), all tested and documented.
- **Three dbt Charts boards:** Sales Trends, Customers and Reps, and Catalog, each with a filter (date range, year, or
  media type), and a variety of chart types.
- **Streamlit app:** a home page with the latest build results, the dbt docs and lineage graph, the boards, and a chat
  page.
- **Chat:** ask questions about the project or the data in plain English. Claude answers by calling the dbt and dbt
  Charts MCP servers, read-only, with a guard on every SQL query it runs.

| | |
|---|---|
| <img src="docs/images/lineage_dag.png" alt="dbt lineage graph from sources through gold to the boards and app" width="400"> | <img src="docs/images/chat.png" alt="Chat answer ranking artists by revenue" width="400"> |
| *The lineage graph, from sources to the boards and app exposures* | *A chat answer, with the tool calls it made* |
| <img src="docs/images/sales_trends.png" alt="Sales Trends board on the Charts page" width="400"> | <img src="docs/images/support_line_chart.png" alt="Support Rep Book of Business line chart" width="400"> |
| *The Sales Trends board, embedded from `dct serve`* | *A line chart from the Customers and Reps board* |

You can see the project in action in this <a href="https://cleanshot.com/share/vf6j5CLC" target="_blank" rel="noopener noreferrer">demo walkthrough</a>.

___

## Architecture

### Data flow

```mermaid
flowchart LR
    src[(Neon Postgres<br/>public: Chinook)] --> brz[bronze<br/>brz_ views]
    brz --> slv[silver<br/>slv_ / int_ views]
    slv --> gold[gold<br/>dim_ / fct_ / agg_ tables]
    gold --> boards[dbt Charts boards]
    gold --> app[Streamlit app]
    boards --> app
```

### Chat

Each question starts both MCP servers, then runs a tool loop: Claude asks for a tool, the bridge checks it and calls
the server, and the result goes back to Claude until it has an answer (up to 10 turns).

```mermaid
sequenceDiagram
    participant U as User
    participant P as Chat page
    participant B as mcp_bridge
    participant M as dbt + dbt Charts MCP servers
    participant C as Claude API
    U->>P: question
    P->>B: run_chat(history)
    B->>M: start both servers, list_tools
    M-->>B: tool definitions
    loop up to 10 turns
        B->>C: messages + tools (+ last turn's tool results)
        break stop_reason is not tool_use
            C-->>B: answer
        end
        C-->>B: tool_use (one or more)
        alt If a dbt show fails check_show
            B->>B: rejection, sent back as an is_error result
        else Otherwise (any other tool, or a show that passes)
            B->>M: call_tool
            M-->>B: result
        end
    end
    B-->>P: answer + tool log
    P-->>U: answer, with the tool calls in an expander
```

How to read the boxes: `loop` repeats, `break` exits the loop early, and `alt` / `else` is an if/otherwise branch
where only one side runs.

Letting a model write SQL against a database means it has to be read-only, and on Neon a role permission alone
doesn't get you there (every role Neon creates can write to any table). So the chat stacks a few layers:

- **A separate role:** the app and chat connect through the `reader` dbt target as `app_reader`, never as the
  build user.
- **Read-only sessions:** `PGOPTIONS="-c default_transaction_read_only=on"` makes Postgres itself refuse any write.
- **A tool allowlist:** the dbt MCP server only exposes `list`, `parse`, `compile`, `show`, and the lineage and node
  details tools. Nothing that builds or runs models.
- **A SQL guard:** every dbt `show` query goes through `check_show`, which parses it with sqlglot, rejects anything
  that isn't a single read query (including a write hidden inside a CTE), and caps the row limit at 500.

___

## Tech stack

| Layer | Choice |
|---|---|
| Language | Python 3.12 |
| Package / env manager | uv |
| Database | Neon Postgres |
| Transformation | dbt Core 1.12 + dbt-postgres 1.11, `dbt_utils`, `codegen` |
| Visualization | dbt Charts 0.13 (`dct`) |
| UI | Streamlit 1.68 |
| Chat | Claude API (`anthropic`), `dbt-mcp` and dbt Charts MCP over the `mcp` SDK, `sqlglot` |

___

## Project structure

```
dbt_experiments/
├── dbt_tutorial/          # the dbt tutorial project, used as a refresher on dbt concepts
├── ecom_warehouse/        # the medallion warehouse over Chinook
│   ├── models/            # bronze/, silver/, gold/, exposures
│   ├── macros/            # brz_passthrough, to_amount, revenue
│   ├── tests/             # singular tests
│   └── charts/            # dbt Charts boards + meta.yml theme
└── app/                   # Streamlit app
    ├── Home.py
    ├── pages/
    └── lib/
```

### Layers at a glance

- **Bronze (`ecom_bronze`, views):** a dbt-owned mirror of the source. No renames, casts, or filters, so if the source
  changes this is the only place that breaks. Every model is one line that calls the `brz_passthrough` macro.
- **Silver (`ecom_silver`, views):** clean, conformed entities (`slv_`). Columns move to snake_case, get cast and
  tested, and business rules get checked here. Joins that more than one gold model needs live in `int_` models.
- **Gold (`ecom_gold`, tables):** a star schema. `core/` holds the dimensions and facts with enforced contracts, and
  `aggregates/` holds the rollups the boards and chat read.
- **App:** a Streamlit multipage app that reads the dbt artifacts, embeds the boards, and runs the chat.

___

## Setup

### Prerequisites

- uv
- A Postgres database (I used Neon) with the Chinook dataset
- Two roles: one that builds (`dbt_user`, needs to create schemas) and one that reads (`app_reader`). Create
  `app_reader` before the first build, since dbt grants it `select` on silver and gold as it builds them.
- An Anthropic API key (Chat page only)

```bash
# 1. Install dependencies
uv sync

# 2. Configure secrets
cp .env.example .env   # then fill in the values

# 3. Install dbt packages and build
cd ecom_warehouse
uv run --env-file ../.env dbt deps
uv run --env-file ../.env dbt build
uv run --env-file ../.env dbt docs generate --static --target-path target/docs
```

What goes in `.env`:

- `NEON_HOST`, `NEON_PORT`, `NEON_DATABASE`: the database connection
- `DBT_NEON_USER`, `DBT_ENV_SECRET_NEON_PASSWORD`: the build role
- `APP_NEON_USER`, `DBT_ENV_SECRET_APP_PASSWORD`: the read-only role for the app and chat
- `ANTHROPIC_API_KEY`: for the Chat page
- `DO_NOT_TRACK=1`: optional, opts out of dbt Charts telemetry

The `DBT_ENV_SECRET_` prefix tells dbt to scrub those values from its logs and artifacts.

### Running the app

```bash
# Terminal 1, from ecom_warehouse/: serve the boards read-only for the Charts page
uv run --env-file ../.env env DBT_TARGET=reader PGOPTIONS='-c default_transaction_read_only=on' dct serve --detach --port 8080

# Terminal 2, from the repo root
uv run --env-file .env streamlit run app/Home.py
```

___

## Common commands

```bash
# From ecom_warehouse/, prefixed with: uv run --env-file ../.env
dbt build -s +exposure:streamlit_app   # build and test everything the app reads
dct validate charts/ --strict          # validate the boards
dct exposures                          # regenerate board exposures after a board change
dct serve --stop --port 8080           # stop the boards server
```

___

## Key patterns

- **Jinja for bronze:** `brz_passthrough` reads each table's column list from the source YAML through dbt's `graph`
  and writes out every column quoted, so the camelCase names come through untouched. Reading the YAML instead of the
  database was on purpose: the YAML is the contract, so a new upstream column is ignored, and a dropped one makes
  bronze fail loudly instead of quietly flowing into silver.
- **One revenue definition:** every aggregate computes revenue with the `revenue()` macro (the sum of invoice line
  totals), and every amount is cast with `to_amount()`, so the money type is defined in one place. A singular test
  checks that each revenue aggregate reconciles to the fact table.
- **Exposures:** `dct exposures` generates an exposure for each board from the models it reads, and the app has a
  hand-written one. That means `dbt build -s +exposure:streamlit_app` builds and tests everything the app depends on,
  and the docs show the boards and app in the lineage graph.
- **Read-only chat:** a separate role, read-only sessions, a tool allowlist, and a SQL guard (see
  [Chat](#chat) above).

___

## Further reading

- [dbt documentation](https://docs.getdbt.com)
- [dbt Charts documentation](https://docs.dbtcharts.com)
- [dbt MCP server](https://github.com/dbt-labs/dbt-mcp)
- [Chinook database](https://github.com/lerocha/chinook-database)
- Thanks to [tutorial-dbt-from-zero](https://github.com/dwickyfp/tutorial-dbt-from-zero) for the refresher I started with

## License

This project is open source and available under the [MIT License](LICENSE).
