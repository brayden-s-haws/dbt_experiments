"""Docs and Lineage: displays dbt's native docs and lineage views."""

from pathlib import Path

import streamlit as st

from lib.artifacts import static_docs_path
from lib.ui import render_sidebar


# --- Gather Documentation ---
@st.cache_data
def read_docs(path: Path, modified_at: float) -> str:
    """Return the docs HTML. modified_at is unused in the body: it is part of the cache key,
    so regenerating the docs (new mtime) forces a fresh read.
    """
    return path.read_text(encoding="utf-8")


# --- Load ---
title = "Ecom Warehouse: Code Documentation and Lineage"
docs_path = static_docs_path()

st.set_page_config(page_title="dbt Experiments", layout="wide")
render_sidebar()
st.title(title)

# Docs must be generated before viewing.
if docs_path is None:
    st.info(
        "No docs yet. Run `dbt docs generate --static --target-path target/docs` "
        "from `ecom_warehouse/`, then reload."
    )
    st.stop()

# --- Display Documentation ---
html = read_docs(docs_path, docs_path.stat().st_mtime)
st.iframe(html, height=900)
