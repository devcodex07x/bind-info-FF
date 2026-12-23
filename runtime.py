# -*- coding: utf-8 -*-
"""
JXE BIND TOOL · runtime state
=============================
In-memory request log, counters and rate limiter (per process).
"""

from __future__ import annotations

import threading
import time
from collections import deque

START = time.time()
_lock = threading.RLock()

COUNTS = {"requests": 0, "api": 0, "errors": 0, "banned_blocked": 0}
TOOL_HITS: dict = {}
LOG = deque(maxlen=400)

# ip -> [window_start, count]
_RATE: dict = {}
# ip -> [locked_until, fail_count]
_LOGIN_FAIL: dict = {}

LOGIN_MAX_FAILS = 5
LOGIN_LOCK_SECONDS = 300


def reset_counters():
    with _lock:
        COUNTS.update({"requests": 0, "api": 0, "errors": 0, "banned_blocked": 0})
        TOOL_HITS.clear()
        LOG.clear()


def record(path, status, ms, ip="?", tool=None, error=None):
    with _lock:
        COUNTS["requests"] += 1
        if path.startswith("/api/"):
            COUNTS["api"] += 1
        if status >= 400:
            COUNTS["errors"] += 1
        if tool:
            TOOL_HITS[tool] = TOOL_HITS.get(tool, 0) + 1
        LOG.appendleft({
            "t": int(time.time() * 1000),
            "path": path[:120],
            "status": int(status),
            "ms": int(ms),
            "ip": ip,
            "tool": tool or "",
            "error": (error or "")[:160],
        })


def rate_limit(ip, per_minute):
    """Simple fixed-window limiter. Returns (allowed, retry_after_seconds)."""
    if not per_minute or per_minute <= 0:
        return True, 0
    now = time.time()
    with _lock:
        slot = _RATE.get(ip)
        if not slot or now - slot[0] >= 60:
            _RATE[ip] = [now, 1]
            return True, 0
        slot[1] += 1
        if slot[1] > per_minute:
            return False, max(1, int(60 - (now - slot[0])))
        return True, 0


def login_blocked(ip):
    now = time.time()
    with _lock:
        rec = _LOGIN_FAIL.get(ip)
        if not rec:
            return False, 0
        locked_until = rec[2] if len(rec) > 2 else 0
        if locked_until and now < locked_until:
            return True, int(locked_until - now)
        # window expired with no lock -> forget the attempt history
        if now - rec[0] > LOGIN_LOCK_SECONDS:
            _LOGIN_FAIL.pop(ip, None)
        return False, 0


def login_failed(ip):
    now = time.time()
    with _lock:
        rec = _LOGIN_FAIL.get(ip)
        # no history, or the previous window is stale -> start a fresh window
        if not rec or now - rec[0] > LOGIN_LOCK_SECONDS:
            _LOGIN_FAIL[ip] = [now, 1, 0]
            return 0
        rec[1] += 1
        if rec[1] >= LOGIN_MAX_FAILS:
            rec[2] = now + LOGIN_LOCK_SECONDS      # lock reached
            return LOGIN_LOCK_SECONDS
        return 0


def login_succeeded(ip):
    with _lock:
        _LOGIN_FAIL.pop(ip, None)


def stats():
    with _lock:
        return {
            "uptime": int(time.time() - START),
            "counts": dict(COUNTS),
            "tools": dict(sorted(TOOL_HITS.items(), key=lambda kv: -kv[1])),
            "log": list(LOG)[:120],
            "processes": 1,
        }
