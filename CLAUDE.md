# CLAUDE.md

## Project Summary

`dbt_experiments` is a learning repo: relearn dbt Core through a tutorial project, then build a
medallion architecture (bronze, silver, gold) over sample ecommerce data in Neon Postgres. Gold models
feed dbt Charts boards and a local Streamlit app showing dbt docs, the DAG, boards, and chat powered by
the dbt MCP servers. Secondary goals: learn uv, and use Jinja creatively somewhere meaningful.

## Working Style: Coaching Mode

This is a learning project. Claude acts as a coach, not the builder.

- **Brayden writes the code.** Claude explains concepts, reviews work, and asks checkpoint questions.
- **Explain before doing.** For each step: why it matters and what the concept is, then Brayden
  implements, then Claude reviews.
- **Hints before answers.** When Brayden is stuck: a hint first, then a partial example, then a full
  solution only if asked.
- **Exceptions where Claude can write directly:** boilerplate and config Brayden explicitly asks for
  (`.gitignore`, `CLAUDE.md`, `.env.example`, Streamlit theme config, MCP server config).
- **uv gets extra hand-holding.** Explain each uv command the first time it is used, including what
  files it changes.
- **Enforce the layer standards.** When reviewing models, check them against the medallion rules
  below and call out violations.
- **No checkpoint questions.** Do not end phases with comprehension quizzes. Explain, review, and flag
  what matters, then move on.
- **Tie back to the real world.** Point out where a pattern matters in production dbt projects.

## Tech Stack

| Layer | Choice |
|---|---|
| Language | Python 3.12 |
| Package / env manager | uv (commit `pyproject.toml`, `uv.lock`, `.python-version`) |
| IDE | PyCharm |
| Database | Neon Postgres, existing test database |
| Transformation | dbt Core 1.12.x + `dbt-postgres` 1.11.x (pinned `>=1.12,<2`) |
| dbt packages | `dbt_utils`, `codegen` (Phases 3 and 4) |
| Visualization | dbt Charts, `dbt-charts[postgresql]`, CLI `dct` (pre-1.0) |
| UI | Streamlit, multipage |
| Chat | Claude API via `anthropic` SDK + `dbt-mcp` and dbt Charts MCP over the `mcp` SDK |
| Secrets | `.env` + dbt `env_var()` |

## Repo Layout

```
dbt_experiments/
├── .env                      # gitignored: real secrets
├── .env.example              # committed: placeholders
├── .gitignore
├── .python-version
├── .streamlit/config.toml    # theme (committed)
├── CLAUDE.md
├── PROJECT_PLAN.md           # gitignored, local only
├── README.md
├── pyproject.toml
├── uv.lock
│
├── dbt_tutorial/             # Phase 3
│   ├── dbt_project.yml
│   ├── profiles.yml          # committed, env_var() only
│   ├── packages.yml
│   ├── seeds/
│   ├── models/
│   │   ├── _sources.yml
│   │   ├── staging/
│   │   ├── intermediate/
│   │   └── marts/
│   ├── macros/
│   └── tests/
│
├── ecom_warehouse/           # Phases 4 to 7
│   ├── dbt_project.yml
│   ├── profiles.yml          # dev (dbt_user) + reader (app_reader) targets
│   ├── packages.yml
│   ├── gold_design.md        # gitignored, local only: star design (grains, keys, decisions)
│   ├── seeds/                # ref_* mapping seeds if needed
│   ├── models/
│   │   ├── bronze/
│   │   ├── silver/
│   │   │   ├── entities/     # sales/, music/, people/ (one YAML + docs file for all three)
│   │   │   └── intermediate/ # int_ joins with more than one gold consumer
│   │   └── gold/
│   │       ├── core/         # dim_dates, dim_tracks, dim_customers, dim_employees, fct_invoice_lines, fct_invoices
│   │       └── aggregates/   # agg_ models (Phase 7)
│   ├── macros/               # brz_passthrough (bronze models), to_amount (money standard)
│   ├── tests/                # singular tests (assert_<rule>.sql)
│   └── charts/               # dbt Charts boards (Phase 7)
│
└── app/                      # Phase 8
    ├── Home.py
    ├── pages/
    │   ├── 1_Docs_and_Lineage.py
    │   ├── 2_Charts.py
    │   └── 3_Chat.py
    └── lib/
        ├── artifacts.py      # read run_results / docs files
        └── mcp_bridge.py     # connects Claude API to MCP servers
```

## Git Workflow

- **One branch per phase**, named `phase/<slug>` (`phase/tutorial`, `phase/bronze`, `phase/silver`, ...).
- Merge to `main` with `git merge --no-ff` once the phase's "Done when" is met, so the phase stays
  visible as a unit in history. A fast-forward merge would erase that boundary. Delete the branch after.
- `main` always holds a working state. No direct commits to `main` while a phase is in flight.
- **Never commit or push without Brayden's explicit go-ahead.** Run the secrets check first:
  `git diff --cached` for `password`, `neon.tech`, `sk-ant`.

## Database Rules

- **Never** create, alter, drop, or write to anything in the `public` schema. It is read only.
- **That rule is convention, not enforcement.** Neon grants every role it creates membership in
  `neon_superuser`, which inherits `pg_write_all_data` and `BYPASSRLS`. The membership cannot be
  revoked: it is granted by `cloud_admin` with `admin_option = f`. So `dbt_user` and `app_reader`
  **can** write to any table, and RLS cannot stop them. The real mitigation is isolation: this
  database holds only a disposable copy of the source data, so writes would be inconsequential.
- dbt writes only to `tutorial_*` and `ecom_*` schemas.
- Builds run as `dbt_user`. The Streamlit app and MCP-powered chat use `app_reader` through the
  `reader` dbt target. `app_reader` is read-only **by convention only**, not by permission, so the
  disabled write tools in the MCP config are load-bearing rather than a second layer of defense.
- Schema names come from `<target.schema>_<custom schema>`, so profile schema `ecom` plus
  `+schema: gold` gives `ecom_gold`.

## Medallion Rules (`ecom_warehouse`)

| | Bronze | Silver | Gold |
|---|---|---|---|
| Purpose | dbt-owned mirror of the source | Clean, conformed entities | Consumption-ready dimensional models |
| Schema | `ecom_bronze` | `ecom_silver` | `ecom_gold` |
| Prefixes | `brz_` | `slv_`, `int_` | `dim_`, `fct_`, `agg_` |
| Materialization | View | View (table if slow) | Table |
| Can select from | `source()` only | Bronze, other silver | Silver, other gold |
| Never selects from | Other models | `source()` | `source()`, bronze |
| Test severity | `warn` | `error` | `error` |
| Contracts | No | No | Yes, enforced on `core/` |
| Readable by `app_reader` | No | Yes | Yes |

**Required tests**

- Bronze: `unique` + `not_null` on each source key, `relationships` on key foreign keys, all `warn`.
- Silver: `unique` + `not_null` on the model key, `relationships` between entities, `accepted_values`
  on every `_status` / `_type` / `_category`, `dbt_utils.expression_is_true` for business rules.
- Gold: grain uniqueness, `not_null` + `relationships` on every dimension foreign key, enforced
  contracts on `core/` models, and every column documented.

**Conventions**

- One model per file; YAML per folder named `_<folder>__models.yml`; doc blocks in `_<folder>__docs.md`.
- Lowercase keywords, 4-space indents, CTEs over subqueries, import CTEs first, end with
  `select * from final`, no trailing semicolons, no `select *` in silver or gold final output.
- Columns are snake_case: `<entity>_id`, `<entity>_key` (gold surrogate), `is_` / `has_`, `<event>_at`,
  `<event>_date`, `<name>_amount` as `numeric(12,2)`, `<name>_count`, `<name>_status`.
- Cast every amount with `{{ to_amount('<expr>') }}`, never a hand-written `::numeric(12,2)`: the macro is
  the single definition of the money standard.
- Generic test arguments go under `arguments:`. A per-test `config: severity: warn` is allowed in silver
  or gold only as a deliberate monitor, with the reason in the column description.
- Descriptions state what the schema allows ("Nullable in the source."), never what today's rows show.
  `int_` and derived columns name their lineage instead. `int_` and fact descriptions open with the grain.
- `int_` models exist only for joins or rollups that more than one gold model needs; a single-consumer
  join lives in the model that uses it.
- Bronze never renames, casts, filters, dedupes, or joins. Silver does all cleaning. Gold never
  re-cleans or re-tests what silver guarantees; fix silver instead.

**Gold specifics**

- Dimensions carry descriptive attributes only, no measures. Counts and spend come from facts or `agg_`.
- Keys are `{{ dbt_utils.generate_surrogate_key(['<qualified col>']) }}` (`text`). Facts compute dimension
  keys from the same ids, so a fact never `ref`s a dimension. A key built from a nullable column is wrapped
  `case when <col> is not null then <key> end`, since the macro hashes null to a non-null value.
- `dim_dates` is the one exception: keyed on `date_day` (`date`), no hash; facts carry `invoice_date`.
- Enforced contracts create the table from the YAML types: write `numeric(12,2)` in full on amounts, leave
  `character varying` without a length.
- Constraints: `primary_key` on each model's key, **no `foreign_key`** (dbt's rebuild drops them with
  `cascade`). `relationships` tests are the foreign key check.
- When a rollup meets a finer-grained table, aggregate to the join key in its own CTE before joining.

## Secrets Rules

- All credentials live in `.env` (gitignored). `.env.example` is committed with placeholders.
- **Claude never reads `.env`**, by any means (Read tool, `cat`, `grep`, a script), not even to debug.
  Deny rules in `.claude/settings.json` enforce it; the rule stands where the patterns do not reach.
  If a value needs checking, ask Brayden to check it and report back.
- `profiles.yml` is committed and reads every value with `env_var()`. Never hardcode a credential or host.
- Use the `DBT_ENV_SECRET_` prefix for passwords so dbt scrubs them from `logs/` and `target/`.
- Run dbt with `uv run --env-file ../.env dbt <command>` from inside a project folder.
- Before any commit during setup, check `git diff --cached` for `password`, `neon.tech`, and `sk-ant`.

## Command Cheat Sheet

Run dbt and dct commands from inside `dbt_tutorial/` or `ecom_warehouse/`.

| Command | Purpose |
|---|---|
| `uv sync` | Install everything from `uv.lock` |
| `uv add <pkg>` / `uv add --dev <pkg>` / `uv remove <pkg>` | Manage dependencies |
| `uv run <cmd>` / `uvx <tool>` | Run in the project env / in a temporary isolated env |
| `uv lock --upgrade-package <pkg>` / `uv tree` | Upgrade one package / show the dependency tree |
| `dbt debug` / `dbt debug --target reader` | Check connection and config |
| `dbt deps` / `dbt seed` | Install packages / load CSV seeds |
| `dbt run -s <sel>` / `dbt test -s <sel>` / `dbt build -s <sel>` | Build, test, or both in DAG order |
| `dbt compile -s <model>` / `dbt show -s <model>` | Render Jinja to `target/compiled/` / preview rows |
| `dbt ls -s +<model>+` | List upstream and downstream |
| `dbt docs generate --static` / `dbt docs serve --port 8081` | Build docs / serve locally |
| `dbt run-operation <macro> --args '{...}'` | Run a macro such as codegen |
| `dct validate charts/ --strict` / `dct render <board> --format html` | Validate / render boards |
| `dct serve` / `dct impact <column>` / `dct docs` | Serve boards / find usages / built-in reference |
| `uv run --env-file .env streamlit run app/Home.py` | Run the app from the repo root |

## Writing Style for Docs and Responses

- Concise and organized with headers and bullets.
- Never use em dashes.

## Scope Note

Analytical models on top of gold are built by Brayden later. Do not scaffold them unless asked.

## Plan and Maintenance

- The detailed plan lives in `PROJECT_PLAN.md` (local only, gitignored). If it is missing, ask Brayden.
- **Claude owns keeping that plan current, without being asked.** As work completes: check off
  Progress Tracker and step items, add Decisions Log and Jinja Tracker entries, record deferred or
  changed work, and update the `Last updated` line at the top.
- **At the end of every phase, before the merge to `main`:** rewrite the plan's **Section 1.0 Session
  Handoff** for the next phase. It is the first thing a new session reads, so it must say what is true
  now, how to operate in this repo, and what carries forward. Fold in anything learned that a fresh
  session would otherwise rediscover the hard way.
- Update this file at the end of each phase with anything that changed.