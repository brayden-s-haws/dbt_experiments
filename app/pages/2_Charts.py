"""Charts: allows users to view and interact with charts on boards using dbt's charts functionality."""

import streamlit as st

from lib.artifacts import get_boards
from lib.services import CHARTS_URL, server_is_up
from lib.ui import render_sidebar

# --- Load ---
title = "Ecom Warehouse: Charts"
server_up = server_is_up(CHARTS_URL)
boards = get_boards()

st.set_page_config(page_title="dbt Experiments", layout="wide")
render_sidebar()
st.title(title)

# Server must be running and charts must exist before loading charts.
if not server_up:
    st.info(
        "Server is not running. "
        "Run `uv run --env-file ../.env env DBT_TARGET=reader PGOPTIONS='-c default_transaction_read_only=on' dct serve --detach --port 8080` "
        "from `ecom_warehouse/`, first."
    )
    st.stop()
if not boards:
    st.info("No chart boards available. Create boards with charts first.")
    st.stop()

# --- Board selector and display ---
board = st.selectbox("Select a board", boards, format_func=lambda b: b.replace("_", " ").capitalize())
st.iframe(f"{CHARTS_URL}/{board}/", height=900)
