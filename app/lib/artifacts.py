"""Service for loading and summarizing the artifacts of dbt builds."""

from collections import Counter
import json
from pathlib import Path


REPO_ROOT = Path(__file__).resolve().parents[2]
TARGET_DIR = REPO_ROOT / "ecom_warehouse" / "target"
RUN_RESULTS_PATH = TARGET_DIR / "run_results.json"
DOCS_PATH = TARGET_DIR / "docs" / "static_index.html"
CHARTS_PATH = REPO_ROOT / "ecom_warehouse" / "charts"


def load_run_results() -> dict | None:
    """Return the latest run results as a dictionary, or None if no results are available."""
    if not RUN_RESULTS_PATH.exists():
        return None
    return json.loads(RUN_RESULTS_PATH.read_text(encoding="utf-8"))


def summarize_run(run_results: dict) -> dict:
    """Return a summary of the run results as a dictionary."""
    command = run_results["args"]["which"]
    target = run_results["args"].get("target", "default")
    finished_at = run_results["metadata"]["generated_at"]
    elapsed_seconds = run_results["elapsed_time"]
    counts = Counter()
    for result in run_results["results"]:
        resource_type = result["unique_id"].split(".")[0]
        status = result["status"]
        counts[(resource_type, status)] += 1
    return {
        "command": command,
        "target": target,
        "finished_at": finished_at,
        "elapsed_seconds": elapsed_seconds,
        "counts": counts,
    }


def static_docs_path() -> Path | None:
    """Return the path to the static documentation file, or None if it does not exist."""
    if not DOCS_PATH.exists():
        return None
    return DOCS_PATH


def get_boards() -> list[str]:
    """Return a list of the existing chart boards for the project."""
    boards = []
    for board in CHARTS_PATH.glob("*.yml"):
        if board.stem == "meta":
            continue
        boards.append(board.stem)
    return sorted(boards)
