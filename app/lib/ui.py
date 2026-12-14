"""Shared Streamlit UI pieces.

Streamlit runs each page as its own script, so anything every page shows
(like the sidebar) lives here and each page calls it.
"""

import streamlit as st

SIDEBAR_NOTE = """
**Refreshing the app**

The app reads dbt's output files in `ecom_warehouse/target/`.

From `ecom_warehouse/`, run:
```bash
uv run --env-file ../.env dbt build
uv run --env-file ../.env dbt docs generate --static --target-path target/docs
```

Commands must be run in this order, every dbt command overwrites `run_results.json`,
so docs go to their own folder to keep the build record intact.

**Managing the charts server**

The Charts page needs `dct serve` running in order for charts to work.

From `ecom_warehouse/`, run:
```bash
uv run --env-file ../.env env DBT_TARGET=reader PGOPTIONS="-c default_transaction_read_only=on" dct serve --detach --port 8080
```

To stop the server, run:
```bash
uv run dct serve --stop --port 8080
```
"""


def render_sidebar() -> None:
    """Render the sidebar, can be called from any page that needs to display it."""
    st.sidebar.markdown(SIDEBAR_NOTE)
