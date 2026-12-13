"""Home: summary of the last dbt command recorded in ecom_warehouse/target/run_results.json."""

import pandas as pd
import streamlit as st

from lib.artifacts import load_run_results, summarize_run
from lib.ui import render_sidebar

# --- Load ---
title = "Ecom Warehouse: Last dbt Run"
results = load_run_results()

st.set_page_config(page_title="dbt Experiments", layout="wide")
render_sidebar()
st.title(title)
# No run_results.json is a normal state (fresh clone, after `dbt clean`), not an error.
if results is None:
    st.info("No run results yet. Run `dbt build` from `ecom_warehouse/`, then reload.")
    st.stop()

# --- Run context ---
summary = summarize_run(results)
command = summary["command"]
target = summary["target"]
finished_at = summary["finished_at"]
elapsed_seconds = summary["elapsed_seconds"]
counts = summary["counts"]

st.caption(f"Command `{command}`, on target `{target}`, finished at {finished_at} ({elapsed_seconds:.1f}s)")

# --- Status banner ---
# Models report error; tests report fail or error. Count both, across every resource type.
errors = sum(n for (_, status), n in counts.items() if status in ("error", "fail"))

# Order matters: check "not a build" first. Any dbt command overwrites run_results.json, and a
# non-build run's statuses mean something else (a compile reports tests as success, not pass).
if command != "build":
    st.warning(f"Last command was {command}, not build, so these counts are not build results.")
elif errors != 0:
    st.error(f"Errors or failures in the last build: {errors}")
# An empty Counter means the selector matched nothing, which is not the same as passing.
elif not counts:
    st.warning("The last build selected no nodes; check the `-s` selector.")
else:
    st.success("Build passed: no errors or failures")

# --- Headline metrics ---
# Keys must match dbt's exact (resource_type, status) pairs: a Counter returns 0 for a mistyped key,
# so a wrong key looks like "nothing happened" instead of failing.
col1, col2, col3, col4 = st.columns(4)
col1.metric("Models built", counts[("model", "success")])
col2.metric("Tests passed", counts[("test", "pass")])
col3.metric("Warnings", counts[("test", "warn")])
col4.metric("Errors", errors)

# --- Counts table ---
# Every (resource_type, status) pair, including ones without a metric (operation hooks, skipped nodes).
rows = [
    {"resource_type": resource_type, "status": status, "count": n}
    for (resource_type, status), n in counts.items()
]
# columns= keeps the headers when rows is empty, so sort_values doesn't raise KeyError on an empty run.
# Sorting keeps the order stable; dbt finishes nodes in a different order each threaded run.
df = pd.DataFrame(rows, columns=["resource_type", "status", "count"])
df = df.sort_values(by=["resource_type", "status"])

st.dataframe(df, hide_index=True)
