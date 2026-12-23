# -*- coding: utf-8 -*-
"""
DC BIND TOOL · runtime configuration
=====================================

- Reads .env  (local secret: ADMIN_USER / ADMIN_PASS / SECRET_KEY / ALLOWED_ORIGINS)
- Reads config.json (everything the admin panel can edit at runtime)
- Real environment variables always win over .env
"""

from __future__ import annotations

import copy
import json
import os
import secrets
import threading

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
CONFIG_FILE = os.path.join(BASE_DIR, "config.json")
ENV_FILE = os.path.join(BASE_DIR, ".env")

_lock = threading.RLock()
_cache = None
_cache_stamp = (0, 0)

# --------------------------------------------------------------------------
# canonical tool ids (must match static/js/tools.js)
# --------------------------------------------------------------------------
TOOL_IDS = [
    "bind-info", "bind-email", "unbind", "change-email", "cancel",
    "eat", "revoke", "history", "platforms", "jwt", "owner", "ban",
]

DEFAULTS = {
    # ---- branding -------------------------------------------------------
    "brand": "DC",
    "brand_sub": "BIND TOOL",
    "tool_name": "DC BIND TOOL",
    "tagline": "Premium Garena bind management suite — secure, fast and fully client-side session handling.",
    "hero_title": "Manage your bind & security layer",
    "developer": "Dev CODEX",
    "telegram": "https://t.me/CODEXX01",
    "telegram_label": "@CODEXX01",
    "version_label": "V3.0 (Premium / Secure)",
    "build": "2026.12",
    "footer_note": "Thank you for using the DC BIND TOOL. Report any bugs directly on Telegram.",

    # ---- theme (injected as CSS variables on every page) -----------------
    "theme": {
        "bg":     "#05060f",
        "text":   "#eef1ff",
        "muted":  "#98a1c7",
        "c1":     "#5ef2ff",
        "c2":     "#7c5cff",
        "c3":     "#ff5cf0",
        "ok":     "#3dffb5",
        "warn":   "#ffc857",
        "err":    "#ff5c7a",
    },

    # ---- tools ----------------------------------------------------------
    "disabled_tools": [],

    # ---- api protection -------------------------------------------------
    #   open        -> only block cross-site browser fetches
    #   same-origin -> block any browser request from a foreign origin (default)
    #   strict      -> also block script/curl clients that send no Origin
    "api_mode": "same-origin",
    "allowed_origins": [],
    "rate_limit_per_min": 120,

    # ---- maintenance / lock ---------------------------------------------
    #   enabled -> the website answers 503 AND the Android app locks itself
    #   in real time (no restart needed).
    "maintenance": {
        "enabled": False,
        "message": "We are performing scheduled maintenance. Please check back in a few minutes.",
    },

    # ---- app online update ----------------------------------------------
    #   pushed to the Android app through /api/app-config; the app compares
    #   `version` with its own and shows the animated update dialog.
    "app_update": {
        "enabled": False,
        "version": "",
        "url": "",
        "message": "",
        "force": False,
    },

    # ---- misc -----------------------------------------------------------
    "show_owner": True,
    "show_stats": True,
}


# --------------------------------------------------------------------------
# .env handling
# --------------------------------------------------------------------------
def read_env_file(path=ENV_FILE):
    out = {}
    if not os.path.exists(path):
        return out
    try:
        with open(path, "r", encoding="utf-8") as fh:
            for line in fh:
                line = line.strip()
                if not line or line.startswith("#") or "=" not in line:
                    continue
                k, v = line.split("=", 1)
                out[k.strip()] = v.strip().strip('"').strip("'")
    except Exception:
        pass
    return out


def _write_env(pairs, path=ENV_FILE):
    lines = [
        "# DC BIND TOOL · secrets (this file is git-ignored)",
        "# Never commit it. On Render / Railway set these in the dashboard instead.",
        "",
    ]
    for k, v in pairs.items():
        lines.append(f"{k}={v}")
    with open(path, "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines) + "\n")
    try:
        os.chmod(path, 0o600)
    except Exception:
        pass


# keys that may also be provided by the hosting platform (Railway / Render)
AMBIENT_KEYS = ("SECRET_KEY", "ADMIN_USER", "ADMIN_PASS",
                "ALLOWED_ORIGINS", "SITE_URL", "API_MODE")


def ensure_env():
    """Make .env the single source of truth for secrets.

    precedence:  real environment variable  >  .env  >  generated value
    The ambient value is mirrored into .env so that a password set in the
    Railway / Render dashboard survives, while panel edits work locally.
    Returns True when the file was (re)written with freshly generated secrets.
    """
    pairs = read_env_file()
    changed = not os.path.exists(ENV_FILE)

    # 1. mirror anything the platform injected
    for k in AMBIENT_KEYS:
        v = (os.environ.get(k) or "").strip()
        if v and pairs.get(k) != v:
            pairs[k] = v
            changed = True

    # 2. generate whatever is still missing
    generated = False
    if not (pairs.get("SECRET_KEY") or "").strip():
        pairs["SECRET_KEY"] = secrets.token_hex(32)
        changed = generated = True
    if not (pairs.get("ADMIN_USER") or "").strip():
        pairs["ADMIN_USER"] = "admin"
        changed = generated = True
    if not (pairs.get("ADMIN_PASS") or "").strip():
        pairs["ADMIN_PASS"] = secrets.token_urlsafe(10)
        changed = generated = True
    pairs.setdefault("ALLOWED_ORIGINS", "")
    pairs.setdefault("SITE_URL", "")
    pairs.setdefault("API_MODE", "same-origin")

    if changed:
        _write_env(pairs)

    # 3. .env now wins over the ambient environment for the rest of this run
    for k, v in pairs.items():
        if v:
            os.environ[k] = v
    return generated


def load_env():
    for k, v in read_env_file().items():
        if v and not (os.environ.get(k) or "").strip():
            os.environ[k] = v


# --------------------------------------------------------------------------
# config.json handling
# --------------------------------------------------------------------------
def _deep_merge(base, over):
    out = copy.deepcopy(base)
    for k, v in (over or {}).items():
        if isinstance(v, dict) and isinstance(out.get(k), dict):
            out[k] = _deep_merge(out[k], v)
        else:
            out[k] = v
    return out


def _sanitise(cfg):
    """Clamp / repair anything an admin could have broken."""
    for key in ("brand", "brand_sub", "tool_name", "developer", "version_label", "build"):
        cfg[key] = str(cfg.get(key) or DEFAULTS[key])[:64]
    cfg["tagline"] = str(cfg.get("tagline") or "")[:400]
    cfg["hero_title"] = str(cfg.get("hero_title") or "")[:160]
    cfg["footer_note"] = str(cfg.get("footer_note") or "")[:400]
    cfg["telegram"] = str(cfg.get("telegram") or "")[:200]
    cfg["telegram_label"] = str(cfg.get("telegram_label") or "")[:64]

    theme = cfg.get("theme") or {}
    clean = {}
    for k, default in DEFAULTS["theme"].items():
        v = str(theme.get(k) or default)
        if not v.startswith("#"):
            v = default
        if len(v) not in (4, 7, 9):
            v = default
        clean[k] = v
    cfg["theme"] = clean

    disabled = cfg.get("disabled_tools") or []
    if not isinstance(disabled, list):
        disabled = []
    cfg["disabled_tools"] = [t for t in disabled if t in TOOL_IDS]

    if cfg.get("api_mode") not in ("open", "same-origin", "strict"):
        cfg["api_mode"] = "same-origin"

    origins = cfg.get("allowed_origins") or []
    if isinstance(origins, str):
        origins = [o.strip() for o in origins.replace("\n", ",").split(",")]
    cfg["allowed_origins"] = [o.rstrip("/") for o in origins if o][:40]

    try:
        cfg["rate_limit_per_min"] = max(10, min(2000, int(cfg.get("rate_limit_per_min") or 120)))
    except Exception:
        cfg["rate_limit_per_min"] = 120

    maint = cfg.get("maintenance") or {}
    cfg["maintenance"] = {
        "enabled": bool(maint.get("enabled")),
        "message": str(maint.get("message") or DEFAULTS["maintenance"]["message"])[:400],
    }

    upd = cfg.get("app_update") or {}
    if not isinstance(upd, dict):
        upd = {}
    cfg["app_update"] = {
        "enabled": bool(upd.get("enabled")),
        "version": str(upd.get("version") or "")[:32],
        "url": str(upd.get("url") or "")[:400],
        "message": str(upd.get("message") or "")[:600],
        "force": bool(upd.get("force")),
    }

    cfg["show_owner"] = bool(cfg.get("show_owner", True))
    cfg["show_stats"] = bool(cfg.get("show_stats", True))
    return cfg


def _file_stamp():
    """Cheap change detector so every gunicorn worker picks up panel edits."""
    try:
        st = os.stat(CONFIG_FILE)
        return (st.st_mtime_ns, st.st_size)
    except OSError:
        return (0, 0)


def _read_cfg():
    raw = {}
    if os.path.exists(CONFIG_FILE):
        try:
            with open(CONFIG_FILE, "r", encoding="utf-8") as fh:
                raw = json.load(fh)
        except Exception:
            raw = {}
    cfg = _sanitise(_deep_merge(DEFAULTS, raw))
    # .env / real env overrides that must not be edited from the panel
    if os.environ.get("API_MODE"):
        cfg["api_mode"] = os.environ["API_MODE"]
    env_origins = os.environ.get("ALLOWED_ORIGINS", "").strip()
    if env_origins:
        extra = [o.rstrip("/") for o in env_origins.replace("\n", ",").split(",") if o.strip()]
        for o in extra:
            if o not in cfg["allowed_origins"]:
                cfg["allowed_origins"].append(o)
    return cfg


def load():
    global _cache, _cache_stamp
    with _lock:
        _cache = _read_cfg()
        _cache_stamp = _file_stamp()
        return _cache


def get():
    """Return the cached config, re-reading config.json when it changed on disk."""
    global _cache, _cache_stamp
    stamp = _file_stamp()
    with _lock:
        if _cache is None or stamp != _cache_stamp:
            _cache = _read_cfg()
            _cache_stamp = stamp
        return _cache


def save(cfg):
    global _cache, _cache_stamp
    cfg = _sanitise(_deep_merge(DEFAULTS, cfg))
    with _lock:
        tmp = CONFIG_FILE + ".tmp"
        with open(tmp, "w", encoding="utf-8") as fh:
            json.dump(cfg, fh, indent=2, ensure_ascii=False)
        os.replace(tmp, CONFIG_FILE)
        _cache = cfg
        _cache_stamp = _file_stamp()
    return cfg


def reset():
    return save(copy.deepcopy(DEFAULTS))


def set_env_var(key, value):
    """Rewrite a single key inside .env (keeps every other line intact)."""
    pairs = read_env_file()
    pairs[key] = str(value)
    _write_env(pairs)
    os.environ[key] = str(value)
    return True


def theme_css(cfg=None):
    """Render the theme as a CSS custom-property block."""
    cfg = cfg or get()
    order = ["bg", "text", "muted", "c1", "c2", "c3", "ok", "warn", "err"]
    return "; ".join(f"--{k}: {cfg['theme'][k]}" for k in order)
