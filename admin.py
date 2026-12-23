# -*- coding: utf-8 -*-
"""
JXE BIND TOOL · Admin console
=============================

Rules ("niyam"):
  * credentials live only in .env  →  ADMIN_USER / ADMIN_PASS
  * session cookie is httpOnly + SameSite=Lax and expires after 12 h
  * every state-changing call needs a per-session CSRF token
  * login is rate limited: 5 wrong tries = 5 minute lockout per IP
  * config writes are sanitised by config.py before they ever hit disk
"""

from __future__ import annotations

import hmac
import os
import secrets
import time

from flask import Blueprint, jsonify, redirect, render_template, request, session

import config
import runtime

admin = Blueprint("admin", __name__, url_prefix="/admin")

SESSION_TTL = 12 * 3600          # 12 hours
MAX_BODY = 64 * 1024


# --------------------------------------------------------------------------
# helpers
# --------------------------------------------------------------------------
def _ip():
    return request.headers.get("X-Real-IP") or request.remote_addr or "?"


def current_user():
    if not session.get("adm"):
        return None
    if time.time() - float(session.get("adm_at") or 0) > SESSION_TTL:
        session.clear()
        return None
    expected = os.environ.get("ADMIN_USER", "")
    if not expected or not hmac.compare_digest(str(session.get("adm_u") or ""), expected):
        session.clear()
        return None
    return session.get("adm_u")


def _csrf_token():
    tok = session.get("csrf")
    if not tok:
        tok = secrets.token_urlsafe(24)
        session["csrf"] = tok
    return tok


def _csrf_ok():
    body = request.get_json(silent=True) or {}
    token = (request.headers.get("X-CSRF-Token")
             or body.get("csrf")
             or request.form.get("csrf")
             or "")
    expected = str(session.get("csrf") or "")
    return bool(expected) and hmac.compare_digest(str(token), expected)


def _guard():
    """For JSON endpoints: must be logged in AND carry a valid CSRF token."""
    if not current_user():
        return jsonify({"ok": False, "error": "Not authorised"}), 401
    if not _csrf_ok():
        return jsonify({"ok": False, "error": "Invalid CSRF token"}), 403
    return None


def _credentials():
    user = os.environ.get("ADMIN_USER", "")
    pw = os.environ.get("ADMIN_PASS", "")
    return user, pw


# --------------------------------------------------------------------------
# pages
# --------------------------------------------------------------------------
@admin.get("/")
def page():
    user = current_user()
    return render_template(
        "admin.html",
        logged_in=bool(user),
        csrf=_csrf_token(),
        cfg=config.get(),
        username=user or "",
        env_ready=bool(os.environ.get("ADMIN_PASS")),
    )


# --------------------------------------------------------------------------
# auth
# --------------------------------------------------------------------------
@admin.post("/login")
def login():
    blocked, wait = runtime.login_blocked(_ip())
    if blocked:
        session.clear()
        return render_template("admin.html", logged_in=False, csrf=_csrf_token(),
                               cfg=config.get(), username="",
                               error=f"Too many attempts — try again in {wait}s."), 429

    user_in = (request.form.get("username") or "").strip()
    pass_in = request.form.get("password") or ""
    expected_user, expected_pass = _credentials()

    ok = (bool(expected_user) and bool(expected_pass)
          and hmac.compare_digest(user_in, expected_user)
          and hmac.compare_digest(pass_in, expected_pass))

    if not ok:
        runtime.login_failed(_ip())
        time.sleep(0.4)
        return render_template("admin.html", logged_in=False, csrf=_csrf_token(),
                               cfg=config.get(), username=user_in,
                               error="Invalid username or password."), 401

    runtime.login_succeeded(_ip())
    session.clear()
    session["adm"] = True
    session["adm_u"] = expected_user
    session["adm_at"] = time.time()
    session["csrf"] = secrets.token_urlsafe(24)
    session.permanent = True
    runtime.record("/admin/login", 200, 0, _ip(), tool="admin-login")
    return redirect("/admin", code=303)


@admin.post("/logout")
def logout():
    if current_user():
        runtime.record("/admin/logout", 200, 0, _ip(), tool="admin-logout")
    session.clear()
    return redirect("/admin", code=303)


# --------------------------------------------------------------------------
# config api
# --------------------------------------------------------------------------
@admin.get("/api/config")
def get_config():
    if not current_user():
        return jsonify({"ok": False, "error": "Not authorised"}), 401
    return jsonify({"ok": True, "cfg": config.get(), "csrf": _csrf_token()})


@admin.post("/api/config")
def save_config():
    denied = _guard()
    if denied:
        return denied
    body = request.get_json(silent=True) or {}
    patch = body.get("cfg")
    if not isinstance(patch, dict):
        return jsonify({"ok": False, "error": "cfg object required"}), 400

    # only accept keys the panel is allowed to touch
    allowed = set(config.DEFAULTS.keys())
    clean = {k: v for k, v in patch.items() if k in allowed}
    try:
        cfg = config.save(clean)
    except Exception as e:
        return jsonify({"ok": False, "error": f"save failed: {e}"}), 500

    runtime.record("/admin/api/config", 200, 0, _ip(), tool="admin-save")
    return jsonify({"ok": True, "cfg": cfg, "theme_css": config.theme_css(cfg)})


@admin.post("/api/reset")
def reset_config():
    denied = _guard()
    if denied:
        return denied
    cfg = config.reset()
    runtime.reset_counters()
    runtime.record("/admin/api/reset", 200, 0, _ip(), tool="admin-reset")
    return jsonify({"ok": True, "cfg": cfg, "theme_css": config.theme_css(cfg)})


@admin.post("/api/password")
def change_password():
    denied = _guard()
    if denied:
        return denied
    body = request.get_json(silent=True) or {}
    new_pass = str(body.get("password") or "")
    confirm = str(body.get("confirm") or "")
    if len(new_pass) < 8:
        return jsonify({"ok": False, "error": "Password must be at least 8 characters"}), 400
    if new_pass != confirm:
        return jsonify({"ok": False, "error": "Passwords do not match"}), 400
    try:
        config.set_env_var("ADMIN_PASS", new_pass)
    except Exception as e:
        return jsonify({"ok": False, "error": f"could not write .env: {e}"}), 500
    runtime.record("/admin/api/password", 200, 0, _ip(), tool="admin-password")
    return jsonify({"ok": True, "message": "Admin password updated"})


@admin.post("/api/session")
def extend_session():
    denied = _guard()
    if denied:
        return denied
    session["adm_at"] = time.time()
    return jsonify({"ok": True, "expires_in": SESSION_TTL})


# --------------------------------------------------------------------------
# observability
# --------------------------------------------------------------------------
@admin.get("/api/stats")
def stats():
    if not current_user():
        return jsonify({"ok": False, "error": "Not authorised"}), 401
    data = runtime.stats()
    data["ok"] = True
    data["cfg_summary"] = {
        "api_mode": config.get()["api_mode"],
        "maintenance": config.get()["maintenance"]["enabled"],
        "disabled_tools": config.get()["disabled_tools"],
        "rate_limit_per_min": config.get()["rate_limit_per_min"],
        "allowed_origins": config.get()["allowed_origins"],
    }
    data["csrf"] = _csrf_token()
    return jsonify(data)
