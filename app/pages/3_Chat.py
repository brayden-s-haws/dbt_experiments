"""Chat: ask questions about the warehouse, answered by Claude through the dbt and dbt Charts MCP servers."""

import anthropic
import streamlit as st

from lib.mcp_bridge import run_chat
from lib.ui import render_sidebar


# --- Load ---
title = "Ecom Warehouse: Chat"
if "chat" not in st.session_state:
    st.session_state.chat = []

st.set_page_config(page_title="dbt Experiments", layout="wide")
render_sidebar()
st.title(title)


def show_log(log: list[dict]) -> None:
    """Show the tool calls behind an answer in a collapsed expander."""
    with st.expander(f"Tool calls ({len(log)})"):
        for entry in log:
            st.markdown(f"**{entry['tool']}**")
            st.json(entry["input"])
            if entry.get("ran") and entry["ran"] != entry["input"]:
                st.caption("Guard changed this to:")
                st.json(entry["ran"])
            st.code(entry["result"][:2000])


# --- History ---
for turn in st.session_state.chat:
    with st.chat_message(turn["role"]):
        st.markdown(turn["content"])
        if turn.get("log"):
            show_log(turn.get("log"))


# --- New Question ---
if question := st.chat_input("Ask about the warehouse's data, models or boards"):
    with st.chat_message("user"):
        st.markdown(question)

    history = [{"role": t["role"], "content": t["content"]} for t in st.session_state.chat] + [{"role": "user", "content": question}]

    with st.chat_message("assistant"):
        with st.spinner("Querying the warehouse..."):
            try:
                answer, log = run_chat(history)
            except anthropic.APIError as e:
                st.error(f"Error: {e}")
                st.stop()
        st.markdown(answer)
        show_log(log)

    st.session_state.chat.append({"role": "user", "content": question})
    st.session_state.chat.append({"role": "assistant", "content": answer, "log": log})
