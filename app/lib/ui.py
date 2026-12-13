"""Shared Streamlit UI pieces.

Streamlit runs each page as its own script, so anything every page shows
(like the sidebar) lives here and each page calls it.
"""

import streamlit as st

SIDEBAR_NOTE = """
**Refreshing this app**

The app reads dbt's output files in `ecom_warehouse/target/`.

From `ecom_warehouse/`, run:
```bash
uv run --env-file ../.env dbt build
uv run --env-file ../.env dbt docs generate --static --target-path target/docs
```

Commands must be run in this order, every dbt command overwrites `run_results.json`,
so docs go to their own folder to keep the build record intact.
"""


def render_sidebar() -> None:
    """Renders the sidebar, can be called from any page that needs to display it."""
    st.sidebar.markdown(SIDEBAR_NOTE)
