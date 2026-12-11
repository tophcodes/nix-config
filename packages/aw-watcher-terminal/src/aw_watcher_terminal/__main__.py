"""Event loop: poll hyprctl, find leaf, post heartbeat. I/O lives here."""

import json
import logging
import os
import socket
import subprocess
import sys
import time
from datetime import datetime, timezone
from typing import Optional

import psutil
import requests

from aw_watcher_terminal.core import (
    build_event_data,
    pick_leaf,
    should_track,
)

LOG = logging.getLogger("aw-watcher-terminal")
SERVER = os.environ.get("AW_SERVER_URL", "http://127.0.0.1:5600")
BUCKET = f"aw-watcher-terminal_{socket.gethostname()}"
POLL_INTERVAL = float(os.environ.get("AW_TERMINAL_POLL", "2"))
PULSETIME = 5.0


def hyprctl_activewindow() -> Optional[dict]:
    """Return the active window dict from hyprctl, or None on failure."""
    try:
        out = subprocess.run(
            ["hyprctl", "activewindow", "-j"],
            capture_output=True, text=True, timeout=2, check=False,
        )
    except (FileNotFoundError, subprocess.TimeoutExpired):
        return None
    if out.returncode != 0 or not out.stdout.strip():
        return None
    try:
        return json.loads(out.stdout)
    except json.JSONDecodeError:
        return None


def ensure_bucket(session: requests.Session) -> None:
    url = f"{SERVER}/api/0/buckets/{BUCKET}"
    payload = {
        "client": "aw-watcher-terminal",
        "type": "currentwindow",
        "hostname": socket.gethostname(),
    }
    try:
        session.post(url, json=payload, timeout=5)
    except requests.RequestException as exc:
        LOG.warning("bucket ensure failed: %s", exc)


def heartbeat(session: requests.Session, data: dict) -> None:
    url = f"{SERVER}/api/0/buckets/{BUCKET}/heartbeat"
    payload = {
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "duration": 0,
        "data": data,
    }
    try:
        session.post(url, json=payload, params={"pulsetime": PULSETIME}, timeout=5)
    except requests.RequestException as exc:
        LOG.warning("heartbeat failed: %s", exc)


def tick(session: requests.Session) -> None:
    window = hyprctl_activewindow()
    if not window:
        return
    if not should_track(window.get("class")):
        return
    pid = window.get("pid")
    if not pid or pid <= 0:
        return
    try:
        root = psutil.Process(pid)
    except psutil.NoSuchProcess:
        return

    leaf = pick_leaf(root, lambda p: p.children(recursive=True))
    if leaf is None:
        return

    try:
        data = build_event_data(leaf)
    except psutil.Error:
        return

    heartbeat(session, data)


def main() -> int:
    logging.basicConfig(
        level=logging.INFO,
        format="%(asctime)s %(levelname)s %(message)s",
    )
    session = requests.Session()

    # Wait for aw-server to come up (up to 60s).
    for _ in range(30):
        try:
            r = session.get(f"{SERVER}/api/0/info", timeout=2)
            if r.ok:
                break
        except requests.RequestException:
            pass
        time.sleep(2)
    else:
        LOG.error("aw-server unreachable at %s", SERVER)
        return 1

    ensure_bucket(session)
    LOG.info("polling every %.1fs, bucket=%s", POLL_INTERVAL, BUCKET)

    while True:
        try:
            tick(session)
        except Exception:
            LOG.exception("tick failed")
        time.sleep(POLL_INTERVAL)


if __name__ == "__main__":
    sys.exit(main())
