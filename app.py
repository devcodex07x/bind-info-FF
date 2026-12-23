# -*- coding: utf-8 -*-
"""
BIND-INFO-FF :: Flask application
==================================

Pages   :  /  ·  /tools  ·  /admin  ·  /maintenance
APIs    :  /api/*  (one endpoint per CLI menu function)
Guards  :  origin / referer / Sec-Fetch-Site protection, per-IP rate limit,
           maintenance gate, admin session + CSRF.

Deploy  :  Railway (Procfile) / Render (render.yaml) / local `python app.py`
"""

from __future__ import annotations

import os
import secrets
import sys
import time
import traceback
import urllib.parse

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import config

# first run -> create .env with generated secrets
GENERATED_SECRETS = config.ensure_env()

from flask import Flask, g, jsonify, redirect, render_template, request  # noqa: E402

import bind_engine as E  # noqa: E402
import runtime  # noqa: E402
from admin import admin as admin_bp  # noqa: E402

app = Flask(__name__)
app.secret_key = os.environ.get("SECRET_KEY") or secrets.token_hex(32)
app.config.update(
    SESSION_COOKIE_HTTPONLY=True,
    SESSION_COOKIE_SAMESITE="Lax",
    SESSION_COOKIE_SECURE=os.environ.get("COOKIE_SECURE", "0") == "1",
    SESSION_COOKIE_NAME="dc_admin",
    MAX_CONTENT_LENGTH=256 * 1024,
    JSON_AS_ASCII=False,
    PREFERRED_URL_SCHEME="https" if os.environ.get("COOKIE_SECURE") == "1" else "http",
)

app.register_blueprint(admin_bp)

BOOT_TIME = time.time()
VERSION = config.DEFAULTS["build"]

# --------------------------------------------------------------------------
# tool metadata (drives the workspace rail)
# --------------------------------------------------------------------------
TOOLS_META = [
    # ---- account info -------------------------------------------------
    dict(id="bind-info",     num="01", group="Account info", title="Check Bind Info",     small="Account & email status",   icon="ic-search",  tone="cyan",    keys="check bind info status email"),
    dict(id="platforms",     num="02", group="Account info", title="Platform Binds",      small="Linked third-party accounts", icon="ic-users", tone="cyan",    keys="bound accounts platform binds"),
    dict(id="history",       num="03", group="Account info", title="Get Login History",   small="Devices & sessions",       icon="ic-clock",   tone="ok",      keys="login history devices sessions"),
    dict(id="owner",         num="04", group="Account info", title="Owner Details",       small="Developer information",    icon="ic-star",    tone="magenta", keys="owner developer details info"),
    # ---- bind actions -------------------------------------------------
    dict(id="bind-email",    num="05", group="Bind actions", title="Bind Email",          small="Attach a recovery email",  icon="ic-mail",    tone="violet",  keys="bind email new otp"),
    dict(id="unbind",        num="06", group="Bind actions", title="Unbind Email",        small="Remove recovery email",    icon="ic-unlink",  tone="magenta", keys="unbind remove email"),
    dict(id="change-email",  num="07", group="Bind actions", title="Change Bind Email",   small="Rebind to a new address",  icon="ic-swap",    tone="ok",       keys="change rebind swap email"),
    dict(id="cancel",        num="08", group="Bind actions", title="Cancel Bind Request", small="Drop a pending request",   icon="ic-xcircle", tone="cyan",     keys="cancel bind request"),
    # ---- tokens -------------------------------------------------------
    dict(id="eat",           num="09", group="Tokens",       title="EAT \u2192 Access Token",  small="Resolve a callback link",  icon="ic-ticket",  tone="violet",  keys="eat to access token convert url"),
    dict(id="jwt",           num="10", group="Tokens",       title="Access Token \u2192 JWT",  small="Generate OB56 session",    icon="ic-shield",  tone="violet",  keys="access token to jwt majorlogin session"),
    dict(id="revoke",        num="11", group="Tokens",       title="Revoke Access Token", small="Log the session out",      icon="ic-logout",  tone="magenta", keys="revoke logout token"),
    # ---- security -----------------------------------------------------
    dict(id="ban",           num="12", group="Security",     title="Access \u2192 Ban",        small="Ban an account by token",  icon="ic-lock",    tone="warn",    keys="ban account token"),
]


def tool_groups():
    """Rail order preserved: group name -> list of tool dicts."""
    out, seen = [], set()
    for t in TOOLS_META:
        g = t.get("group") or "Tools"
        if g not in seen:
            seen.add(g)
            out.append({"name": g, "items": []})
        out[-1]["items"].append(t)
    return out

PATH_TOOL = {
    "/api/bind-info": "bind-info",
    "/api/email/send-otp": "bind-email",
    "/api/email/verify-otp": "bind-email",
    "/api/email/create-bind": "bind-email",
    "/api/identity/verify": "unbind",
    "/api/email/unbind": "unbind",
    "/api/email/rebind": "change-email",
    "/api/email/cancel": "cancel",
    "/api/eat": "eat",
    "/api/revoke": "revoke",
    "/api/history": "history",
    "/api/platforms": "platforms",
    "/api/jwt": "jwt",
    "/api/owner": "owner",
    "/api/ban": "ban",
}

# which tools need which endpoint — a path is only blocked when EVERY tool that
# needs it has been switched off (bind-info is shared by five flows)
PATH_OWNERS = {
    "/api/bind-info":          {"bind-info", "bind-email", "unbind", "change-email", "ban"},
    "/api/email/send-otp":     {"bind-email", "change-email"},
    "/api/email/verify-otp":   {"bind-email"},
    "/api/email/create-bind":  {"bind-email"},
    "/api/identity/verify":    {"unbind", "change-email"},
    "/api/email/unbind":       {"unbind"},
    "/api/email/rebind":       {"change-email"},
    "/api/email/cancel":       {"cancel"},
    "/api/eat":                {"eat"},
    "/api/revoke":             {"revoke"},
    "/api/history":            {"history"},
    "/api/platforms":          {"platforms"},
    "/api/jwt":                {"jwt"},
    "/api/owner":              {"owner"},
    "/api/ban":                {"ban"},
}


# --------------------------------------------------------------------------
# helpers
# --------------------------------------------------------------------------
def _body():
    data = request.get_json(silent=True)
    if isinstance(data, dict):
        return data
    return request.form.to_dict() if request.form else {}


def _tok(data):
    return str(data.get("token") or data.get("access_token") or "").strip()


def _need(data, *keys):
    missing = [k for k in keys if not str(data.get(k) or "").strip()]
    return ", ".join(missing) if missing else None


def _ok(**kw):
    kw.setdefault("ok", True)
    kw.setdefault("error", None)
    return jsonify(kw)


def _bad(msg, status=400, **kw):
    payload = {"ok": False, "error": str(msg)}
    payload.update(kw)
    return jsonify(payload), status


def _client_ip():
    return request.headers.get("X-Real-IP") or request.remote_addr or "?"


# --------------------------------------------------------------------------
# template context  (everything the admin can change lives here)
# --------------------------------------------------------------------------
@app.context_processor
def inject_globals():
    cfg = config.get()
    return {
        "cfg": cfg,
        "theme_css": config.theme_css(cfg),
        "tools": TOOLS_META,
        "tool_groups": tool_groups(),
        "disabled_tools": set(cfg["disabled_tools"]),
        "app_version": cfg["build"],
        "is_admin": bool(session_user()),
    }


def session_user():
    from admin import current_user
    try:
        return current_user()
    except Exception:
        return None


# --------------------------------------------------------------------------
# guards : maintenance gate + api protection + rate limit
# --------------------------------------------------------------------------
def _allowed_origins():
    cfg = config.get()
    allowed = {o.rstrip("/") for o in cfg.get("allowed_origins", []) if o}
    allowed.add(request.host_url.rstrip("/"))
    # behind a proxy / tunnel (Cloudflare, localhost.run, Railway, Render) the
    # browser talks https while WSGI still sees http — rebuild the origin from
    # the forwarded headers so same-origin API calls are not rejected.
    fwd_proto = (request.headers.get("X-Forwarded-Proto")
                 or request.headers.get("X-Forwarded-Protocol") or "").split(",")[0].strip()
    fwd_host = (request.headers.get("X-Forwarded-Host")
                or request.headers.get("X-Forwarded-Server") or "").split(",")[0].strip()
    if fwd_proto and fwd_host:
        allowed.add(f"{fwd_proto}://{fwd_host}")
    elif fwd_proto:
        allowed.add(f"{fwd_proto}://{request.host}")
    for key in ("SITE_URL", "PUBLIC_URL"):
        v = (os.environ.get(key) or "").strip().rstrip("/")
        if v:
            allowed.add(v)
    return {o.rstrip("/") for o in allowed if o}


def _netloc_host(n):
    n = (n or "").strip().lower()
    if n.endswith(":443"):
        n = n[:-4]
    elif n.endswith(":80"):
        n = n[:-3]
    return n


def _is_this_site(o):
    """True when an origin/referer belongs to the host we are serving.

    Comparing hosts (instead of scheme+host) keeps the API usable behind a
    proxy or tunnel where the browser is on https but WSGI still sees http.
    """
    if not o:
        return False
    parts = urllib.parse.urlsplit(o)
    if not parts.netloc:
        return False
    host = (request.headers.get("X-Forwarded-Host") or "").split(",")[0].strip()
    host = host or request.host
    return _netloc_host(parts.netloc) == _netloc_host(host)


def _origin_block():
    """Return an error string when this request must not use the API."""
    cfg = config.get()
    mode = cfg.get("api_mode", "same-origin")

    origin = (request.headers.get("Origin") or "").strip().rstrip("/")
    referer = (request.headers.get("Referer") or "").strip()
    sfs = (request.headers.get("Sec-Fetch-Site") or "").strip().lower()
    allowed = _allowed_origins()

    # 1. browser explicitly says the request comes from another site
    if sfs == "cross-site":
        return "cross-site API usage is not allowed"

    # 2. an Origin header must belong to this deployment or a whitelisted one
    if (origin and origin.lower() != "null"
            and origin not in allowed and not _is_this_site(origin)):
        return f"origin '{origin}' is not allowed to use this API"

    # 3. sandboxed / opaque origin
    if origin.lower() == "null":
        return "opaque origins are not allowed to use this API"

    # 4. fall back to the referer origin when the browser sends one
    if referer:
        parts = urllib.parse.urlsplit(referer)
        ref_origin = f"{parts.scheme}://{parts.netloc}".rstrip("/")
        if ref_origin and ref_origin not in allowed and not _is_this_site(ref_origin):
            return f"origin '{ref_origin}' is not allowed to use this API"

    # 5. strict mode also refuses clients that send neither Origin nor
    #    Sec-Fetch-Site (curl, scripts, other servers).  The health endpoint
    #    must stay reachable for Railway / Render probes.
    if mode == "strict" and not origin and not sfs and request.path != "/api/ping":
        return "direct (non-browser) API clients are disabled"

    return None


@app.before_request
def gate():
    g.t0 = time.time()
    path = request.path

    if path.startswith("/static/") or path.startswith("/admin"):
        return None

    cfg = config.get()

    # maintenance mode ------------------------------------------------------
    # /api/ping and /api/app-config stay reachable so the Android app can
    # discover the lock state (and the message) in real time and show its
    # own animated lock screen instead of a dead request.
    if cfg["maintenance"]["enabled"] and path not in ("/api/ping", "/api/app-config"):
        if request.method == "GET" and path == "/maintenance":
            return None
        return render_template("maintenance.html",
                               message=cfg["maintenance"]["message"]), 503

    # api protection --------------------------------------------------------
    if path.startswith("/api/"):
        allowed, retry = runtime.rate_limit(_client_ip(), cfg.get("rate_limit_per_min", 120))
        if not allowed:
            runtime.record(path, 429, 0, _client_ip(), PATH_TOOL.get(path))
            g._logged = True
            return _bad(f"Rate limit exceeded — retry in {retry}s", 429)
        reason = _origin_block()
        if reason:
            runtime.record(path, 403, 0, _client_ip(), PATH_TOOL.get(path), error=reason)
            g._logged = True
            return _bad(reason, 403)

        # admin disabled one or more tools --------------------------------
        owners = PATH_OWNERS.get(path)
        if owners:
            disabled = set(cfg.get("disabled_tools") or [])
            if owners and owners.issubset(disabled):
                runtime.record(path, 403, 0, _client_ip(), PATH_TOOL.get(path),
                               error="tool disabled by administrator")
                g._logged = True
                return _bad("This function has been disabled by the administrator", 403)

    return None


@app.after_request
def finish(resp):
    dt = int((time.time() - getattr(g, "t0", time.time())) * 1000)
    try:
        if not getattr(g, "_logged", False) and not request.path.startswith("/static/"):
            err = None
            if resp.status_code >= 400:
                try:
                    err = (resp.get_json(silent=True) or {}).get("error")
                except Exception:
                    err = None
            runtime.record(request.path, resp.status_code, dt, _client_ip(),
                           PATH_TOOL.get(request.path), error=err)
    except Exception:
        pass

    resp.headers.setdefault("X-Content-Type-Options", "nosniff")
    resp.headers.setdefault("X-Frame-Options", "SAMEORIGIN")
    resp.headers.setdefault("Referrer-Policy", "strict-origin-when-cross-origin")
    resp.headers.setdefault("X-Permitted-Cross-Domain-Policies", "none")
    resp.headers.setdefault(
        "Content-Security-Policy",
        "default-src 'self'; base-uri 'self'; object-src 'none'; frame-ancestors 'self'; "
        "form-action 'self'; script-src 'self' 'unsafe-inline'; "
        "style-src 'self' 'unsafe-inline' https://fonts.googleapis.com; "
        "font-src 'self' https://fonts.gstatic.com; img-src 'self' data: https:; "
        "connect-src 'self'"
    )
    if request.path.startswith("/api/") or request.path.startswith("/admin/"):
        resp.headers["Cache-Control"] = "no-store"
    return resp


# --------------------------------------------------------------------------
# pages
# --------------------------------------------------------------------------
@app.route("/")
def index():
    return render_template("index.html")


@app.route("/tools")
def tools():
    return render_template("tools.html")


@app.route("/maintenance")
def maintenance():
    if not config.get()["maintenance"]["enabled"]:
        return redirect("/", code=302)
    return render_template("maintenance.html",
                           message=config.get()["maintenance"]["message"]), 503


@app.route("/admin")
def admin_root():
    """Accept /admin as well as the blueprint's canonical /admin/."""
    return redirect("/admin/", code=302)


# --------------------------------------------------------------------------
# realtime / meta
# --------------------------------------------------------------------------
@app.route("/api/ping", methods=["GET", "POST"])
def ping():
    cfg = config.get()
    return jsonify({
        "ok": True,
        "status": "maintenance" if cfg["maintenance"]["enabled"] else "operational",
        "version": cfg["build"],
        "uptime": int(time.time() - BOOT_TIME),
        "server_time": int(time.time() * 1000),
        "engine": "Garena MSDK 4.0.30",
        "protocol": f"{E._m.OB_VERSION} / client {E._m.CLIENT_VERSION}",
        "api_mode": cfg["api_mode"],
        "tools_online": len(TOOLS_META) - len(cfg["disabled_tools"]),
    })


@app.route("/api/owner", methods=["GET", "POST"])
def owner():
    cfg = config.get()
    return _ok(owner={
        "developer": cfg["developer"],
        "telegram": cfg["telegram"],
        "telegram_label": cfg["telegram_label"],
        "tool": cfg["tool_name"],
        "version": cfg["version_label"],
        "note": cfg["footer_note"],
    })


@app.route("/api/app-config", methods=["GET", "POST"])
def app_config():
    """Everything the native Android client needs for live control.

    Polled by the app every few seconds: branding, lock state (maintenance),
    disabled tools and the online-update prompt.  Reachable even while the
    site is in maintenance so the app can render its lock screen.
    """
    cfg = config.get()
    return _ok(
        tool_name=cfg["tool_name"],
        brand=cfg["brand"],
        developer=cfg["developer"],
        telegram=cfg["telegram"],
        telegram_label=cfg["telegram_label"],
        version_label=cfg["version_label"],
        build=cfg["build"],
        footer_note=cfg["footer_note"],
        maintenance=cfg["maintenance"],
        app_update=cfg["app_update"],
        disabled_tools=cfg["disabled_tools"],
        api_mode=cfg["api_mode"],
        show_owner=cfg["show_owner"],
        show_stats=cfg["show_stats"],
    )


# --------------------------------------------------------------------------
# menu 1 : check bind info
# --------------------------------------------------------------------------
@app.post("/api/bind-info")
def api_bind_info():
    t = _tok(_body())
    if not t:
        return _bad("Access token is required")
    try:
        return _ok(**E.bind_info(t))
    except Exception:
        return _bad(traceback.format_exc(limit=1), 500)


# --------------------------------------------------------------------------
# menu 2 : bind email
# --------------------------------------------------------------------------
@app.post("/api/email/send-otp")
def api_send_otp():
    d = _body()
    t, email = _tok(d), str(d.get("email") or "").strip()
    if not t:
        return _bad("Access token is required")
    if not email:
        return _bad("Email is required")
    try:
        return _ok(**E.send_otp(t, email, region=str(d.get("region") or "PK")))
    except Exception:
        return _bad(traceback.format_exc(limit=1), 500)


@app.post("/api/email/verify-otp")
def api_verify_otp():
    d = _body()
    t, email, otp = _tok(d), str(d.get("email") or "").strip(), str(d.get("otp") or "").strip()
    if not t:
        return _bad("Access token is required")
    if not email:
        return _bad("Email is required")
    if not otp:
        return _bad("OTP is required")
    try:
        return _ok(**E.verify_otp(t, email, otp))
    except Exception:
        return _bad(traceback.format_exc(limit=1), 500)


@app.post("/api/email/create-bind")
def api_create_bind():
    d = _body()
    t = _tok(d)
    if not t:
        return _bad("Access token is required")
    miss = _need(d, "email", "verifier_token", "sec_code")
    if miss:
        return _bad(f"Missing field(s): {miss}")
    try:
        return _ok(**E.create_bind(t, str(d.get("email")).strip(),
                                   str(d.get("verifier_token")).strip(),
                                   d.get("sec_code")))
    except Exception:
        return _bad(traceback.format_exc(limit=1), 500)


# --------------------------------------------------------------------------
# menu 3 / 4 : unbind + change
# --------------------------------------------------------------------------
@app.post("/api/identity/verify")
def api_verify_identity():
    d = _body()
    t, email = _tok(d), str(d.get("email") or "").strip()
    otp = str(d.get("otp") or "").strip()
    code = str(d.get("code") or "").strip()
    if not t:
        return _bad("Access token is required")
    if not email:
        return _bad("Email is required")
    if not otp and not code:
        return _bad("Enter the OTP or your 6-digit security code")
    try:
        return _ok(**E.verify_identity(t, email, otp=otp or None, code=code or None))
    except Exception:
        return _bad(traceback.format_exc(limit=1), 500)


@app.post("/api/email/unbind")
def api_unbind():
    d = _body()
    t = _tok(d)
    if not t:
        return _bad("Access token is required")
    if not str(d.get("identity_token") or "").strip():
        return _bad("identity_token missing - verify your identity first")
    try:
        return _ok(**E.unbind(t, str(d.get("identity_token")).strip()))
    except Exception:
        return _bad(traceback.format_exc(limit=1), 500)


@app.post("/api/email/rebind")
def api_rebind():
    d = _body()
    t = _tok(d)
    new_email = str(d.get("new_email") or d.get("email") or "").strip()
    if not t:
        return _bad("Access token is required")
    if not new_email:
        return _bad("New email is required")
    if not str(d.get("identity_token") or "").strip():
        return _bad("identity_token missing - verify your identity first")
    try:
        return _ok(**E.rebind(
            t, new_email,
            str(d.get("identity_token")).strip(),
            verifier_token=str(d.get("verifier_token") or "").strip() or None,
            new_otp=str(d.get("new_otp") or d.get("otp") or "").strip() or None,
        ))
    except Exception:
        return _bad(traceback.format_exc(limit=1), 500)


# --------------------------------------------------------------------------
# menu 5 : cancel bind request
# --------------------------------------------------------------------------
@app.post("/api/email/cancel")
def api_cancel():
    t = _tok(_body())
    if not t:
        return _bad("Access token is required")
    try:
        return _ok(**E.cancel_request(t))
    except Exception:
        return _bad(traceback.format_exc(limit=1), 500)


# --------------------------------------------------------------------------
# menu 6 : EAT -> access token
# --------------------------------------------------------------------------
@app.post("/api/eat")
def api_eat():
    d = _body()
    src = str(d.get("input") or d.get("eat") or "").strip()
    if not src:
        return _bad("Paste an EAT token or a full EAT URL")
    try:
        return _ok(**E.eat_to_token(src))
    except Exception:
        return _bad(traceback.format_exc(limit=1), 500)


# --------------------------------------------------------------------------
# menu 7 : revoke access token
# --------------------------------------------------------------------------
@app.post("/api/revoke")
def api_revoke():
    t = _tok(_body())
    if not t:
        return _bad("Access token is required")
    try:
        return _ok(**E.revoke_token(t))
    except Exception:
        return _bad(traceback.format_exc(limit=1), 500)


# --------------------------------------------------------------------------
# menu 8 : login history
# --------------------------------------------------------------------------
@app.post("/api/history")
def api_history():
    d = _body()
    t = _tok(d) or str(d.get("jwt") or "").strip()
    if not t:
        return _bad("Access token or JWT is required")
    try:
        return _ok(**E.login_history(t))
    except Exception:
        return _bad(traceback.format_exc(limit=1), 500)


# --------------------------------------------------------------------------
# menu 9 : platform binds
# --------------------------------------------------------------------------
@app.post("/api/platforms")
def api_platforms():
    t = _tok(_body())
    if not t:
        return _bad("Access token is required")
    try:
        return _ok(**E.platform_binds(t))
    except Exception:
        return _bad(traceback.format_exc(limit=1), 500)


# --------------------------------------------------------------------------
# menu 10 : access token -> JWT
# --------------------------------------------------------------------------
@app.post("/api/jwt")
def api_jwt():
    t = _tok(_body())
    if not t:
        return _bad("Access token is required")
    try:
        return _ok(**E.access_to_jwt(t))
    except Exception:
        return _bad(traceback.format_exc(limit=1), 500)


# --------------------------------------------------------------------------
# menu 12 : access token -> BAN  (requires an explicit acknowledgement)
# --------------------------------------------------------------------------
@app.post("/api/ban")
def api_ban():
    d = _body()
    t = _tok(d)
    if not t:
        return _bad("Access token is required")
    if str(d.get("ack") or "") != "1":
        return _bad("Confirmation required — tick the acknowledgement box first")
    if "ban" in config.get()["disabled_tools"]:
        return _bad("This function has been disabled by the administrator", 403)
    try:
        return _ok(**E.ban_account(t))
    except Exception:
        return _bad(traceback.format_exc(limit=1), 500)


# --------------------------------------------------------------------------
# errors
# --------------------------------------------------------------------------
@app.errorhandler(404)
def not_found(_e):
    p = request.path

    # /admin.html · /admin/index.html · /admin/login … → the real console
    if p == "/admin" or p.rstrip("/") == "/admin" or p.startswith("/admin."):
        return redirect("/admin/", code=302)
    if p.startswith("/admin/"):
        known = ("/admin/login", "/admin/logout", "/admin/api/")
        if p.startswith("/admin/api/"):
            return _bad("Endpoint not found", 404)
        if not p.startswith(known):
            return redirect("/admin/", code=302)

    if p.startswith("/api/"):
        return _bad("Endpoint not found", 404)

    return render_template("404.html"), 404


@app.errorhandler(405)
def method_not_allowed(_e):
    return _bad("Method not allowed", 405)


@app.errorhandler(413)
def too_large(_e):
    return _bad("Payload too large", 413)


@app.errorhandler(500)
def server_error(_e):
    return _bad("Internal server error", 500)


if __name__ == "__main__":
    port = int(os.environ.get("PORT") or 8080)
    cfg = config.get()
    print("\n  DC BIND TOOL :: web running on http://127.0.0.1:%d" % port)
    print("  admin panel   : http://127.0.0.1:%d/admin" % port)
    print("  api mode      : %s" % cfg["api_mode"])
    print("  admin user    : %s" % (os.environ.get("ADMIN_USER") or "admin"))
    if GENERATED_SECRETS:
        print("  admin pass    : %s   (written to .env — change it in the panel)"
              % os.environ.get("ADMIN_PASS"))
        print("  !! secrets were generated for this run — set ADMIN_USER / ADMIN_PASS")
        print("  !! as environment variables on Railway / Render for a stable login")
    else:
        print("  admin pass    : read from .env / environment")
    print("")
    app.run(host="0.0.0.0", port=port, debug=os.environ.get("FLASK_DEBUG") == "1")
