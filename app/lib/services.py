"""Service for checking the status of the dbt charts server."""

from urllib.error import URLError
from urllib.request import urlopen

CHARTS_URL = "http://localhost:8080"


def server_is_up(url: str) -> bool:
    """Return True if the charts server is up, False otherwise.

    Used by the Charts page to determine if the charts server is running, prior to serving content.
    """
    try:
        with urlopen(url, timeout=3):
            pass
    except (URLError, TimeoutError):
        return False
    return True

