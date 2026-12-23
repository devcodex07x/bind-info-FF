# -*- coding: utf-8 -*-
"""
BIND-INFO-FF :: Web Engine
==========================

Flask layer (app.py) ke liye plain dict-returning functions.

NOTE: main.py ko bilkul modify nahi kiya gaya. Uske already tested
crypto / protobuf / login helpers ko yahan *reuse* kiya gaya hai
(`import main as _m`) — isliye CLI aur website dono ek hi logic use karte hain.
"""

from __future__ import annotations

import hashlib
import urllib.parse
from datetime import datetime

import requests
import urllib3

import main as _m  # existing CLI module - reused, NEVER modified

urllib3.disable_warnings(urllib3.exceptions.InsecureRequestWarning)

# --------------------------------------------------------------------------
# constants
# --------------------------------------------------------------------------
TIMEOUT = 15
LONG_TIMEOUT = 45
APP_ID = "100067"
OAUTH = "https://100067.connect.garena.com"
OTRSS = "https://api-otrss.garena.com/support/callback/"
MSDK_UA = "GarenaMSDK/4.0.30"
BROWSER_UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
              "(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36")

# same constant the CLI uses for oauth/logout (line 609 of main.py)
REFRESH_TOKEN = "1380dcb63ab3a077dc05bdf0b25ba4497c403a5b4eae96d7203010eafa6c83a8"


def _hdr(ua=MSDK_UA, ctype="application/x-www-form-urlencoded"):
    h = {"User-Agent": ua, "Accept": "application/json", "Connection": "Keep-Alive"}
    if ctype:
        h["Content-Type"] = ctype
    return h


def _request(method, url, *, headers=None, timeout=TIMEOUT, **kw):
    """GET/POST helper. TLS verify ON by default; only on an SSLError the
    request is retried once without verification (some game endpoints ship
    odd certificate chains)."""
    h = headers or _hdr()
    try:
        return requests.request(method, url, headers=h, timeout=timeout, **kw)
    except requests.exceptions.SSLError:
        kw["verify"] = False
        return requests.request(method, url, headers=h, timeout=timeout, **kw)


def _json(r):
    try:
        return r.json()
    except Exception:
        return None


def _fail(msg, **extra):
    out = {"ok": False, "error": str(msg), "result": None, "data": None, "raw": ""}
    out.update(extra)
    return out


def _garena(path, data, timeout=TIMEOUT, method="POST"):
    """Call a Garena endpoint and normalise the response envelope."""
    url = path if path.startswith("http") else f"{OAUTH}{path}"
    try:
        if method == "GET":
            r = _request("GET", url, params=data, timeout=timeout)
        else:
            r = _request("POST", url, data=data, timeout=timeout)
    except Exception as e:
        return _fail(f"Network error: {e}")

    body = r.text
    d = _json(r)
    result = d.get("result") if isinstance(d, dict) else None

    error = None
    if r.status_code != 200:
        error = f"HTTP {r.status_code}"
    elif not isinstance(d, dict):
        error = "Unrecognized response from server"
    elif d.get("error") or d.get("error_code"):
        error = d.get("error") or d.get("error_code")
    elif result is not None and result != 0:
        error = d.get("message") or f"Failed (result code: {result})"

    return {
        "ok": error is None,
        "http": r.status_code,
        "result": result,
        "error": error,
        "data": d,
        "raw": body[:4000],
    }


# --------------------------------------------------------------------------
# player / bind info
# --------------------------------------------------------------------------
def player_info(token):
    """Resolve UID / nickname / region by following the Garena support callback."""
    url = f"{OTRSS}?access_token={urllib.parse.quote(str(token))}"
    r = _request("GET", url, headers={"User-Agent": BROWSER_UA},
                 timeout=TIMEOUT, allow_redirects=True)
    q = urllib.parse.parse_qs(urllib.parse.urlparse(r.url).query)

    def g(k, d=""):
        return (q.get(k) or [d])[0]

    return {
        "uid": g("account_id"),
        "nickname": urllib.parse.unquote(g("nickname")),
        "region": g("region"),
        "valid": bool(g("account_id")),
    }


def bind_info(token):
    """Option 1 : CHECK BIND INFO"""
    out = {
        "ok": False, "error": None, "player": None, "token_valid": False,
        "email": "", "email_to_be": "", "countdown": 0, "countdown_human": "",
        "result": None, "summary": "", "raw": "",
    }

    try:
        p = player_info(token)
        out["player"] = {"uid": p["uid"] or "-", "nickname": p["nickname"] or "-",
                         "region": p["region"] or "-"}
        out["token_valid"] = p["valid"]
    except Exception as e:
        out["player_error"] = str(e)

    r = _garena("/game/account_security/bind:get_bind_info",
                {"app_id": APP_ID, "access_token": token}, method="GET")
    d = r["data"] or {}

    email = d.get("email") or ""
    to_be = d.get("email_to_be") or ""
    try:
        cd = int(d.get("request_exec_countdown") or 0)
    except Exception:
        cd = 0

    out["email"] = email
    out["email_to_be"] = to_be
    out["countdown"] = cd
    out["countdown_human"] = _m.convert_seconds(cd) if cd else ""
    out["result"] = d.get("result")
    out["raw"] = r["raw"]
    out["has_email"] = bool(email)

    if email and not to_be:
        out["summary"] = f"Email confirmed: {email}"
    elif not email and to_be:
        out["summary"] = f"Pending confirmation: {to_be}"
        if cd:
            out["summary"] += f"  ·  confirms in {out['countdown_human']}"
    else:
        out["summary"] = "No recovery email set on this account"

    if not out["token_valid"] and not r["ok"]:
        out["error"] = r["error"] or "Invalid or expired access token"
    elif not r["ok"]:
        out["error"] = r["error"]
    else:
        out["ok"] = True

    return out


# --------------------------------------------------------------------------
# email bind flow
# --------------------------------------------------------------------------
def send_otp(token, email, region="PK", locale=None):
    """Step : send an OTP code to an email address."""
    if not email or "@" not in email:
        return _fail("Please enter a valid email address")
    region = (region or "PK").upper()
    locale = locale or f"en_{region}"
    r = _garena("/game/account_security/bind:send_otp", {
        "email": email, "locale": locale, "region": region,
        "app_id": APP_ID, "access_token": token,
    })
    return {**r, "email": email}


def verify_otp(token, email, otp, otp_type="1"):
    """Step : verify the OTP -> returns verifier_token."""
    if not otp:
        return _fail("OTP is required")
    r = _garena("/game/account_security/bind:verify_otp", {
        "app_id": APP_ID, "access_token": token, "email": email,
        "code": otp, "otp": otp, "type": otp_type,
    })
    vt = (r["data"] or {}).get("verifier_token") or ""
    r["verifier_token"] = vt
    if r["ok"] and not vt:
        r["ok"] = False
        r["error"] = "Server did not return a verifier_token"
    return r


def create_bind(token, email, verifier_token, sec_code):
    """Final step of BIND EMAIL."""
    sec_code = str(sec_code or "").strip()
    if not sec_code.isdigit() or len(sec_code) != 6:
        return _fail("Security code must be exactly 6 digits")
    if not verifier_token:
        return _fail("verifier_token missing - verify the OTP first")
    r = _garena("/game/account_security/bind:create_bind_request", {
        "email": email, "app_id": APP_ID, "access_token": token,
        "verifier_token": verifier_token, "secondary_password": sec_code,
    })
    return r


def verify_identity(token, email, otp=None, code=None):
    """Shared by UNBIND / CHANGE -> returns identity_token."""
    data = {"email": email, "app_id": APP_ID, "access_token": token}
    if code:
        data["secondary_password"] = hashlib.sha256(str(code).encode("utf-8")).hexdigest()
    elif otp:
        data["otp"] = otp
    else:
        return _fail("Provide either an OTP or the 6-digit security code")

    r = _garena("/game/account_security/bind:verify_identity", data)
    it = (r["data"] or {}).get("identity_token") or ""
    r["identity_token"] = it
    if r["ok"] and not it:
        r["ok"] = False
        r["error"] = "Identity verification failed - no identity_token returned"
    return r


def rebind(token, new_email, identity_token, verifier_token=None, new_otp=None):
    """Final step of CHANGE BIND EMAIL."""
    if not identity_token:
        return _fail("identity_token missing - verify your identity first")
    if not verifier_token:
        v = verify_otp(token, new_email, new_otp)
        if not v["ok"]:
            return v
        verifier_token = v["verifier_token"]
    r = _garena("/game/account_security/bind:create_rebind_request", {
        "identity_token": identity_token, "email": new_email,
        "app_id": APP_ID, "verifier_token": verifier_token,
        "access_token": token,
    })
    return r


def unbind(token, identity_token):
    """Final step of UNBIND EMAIL."""
    if not identity_token:
        return _fail("identity_token missing - verify your identity first")
    return _garena("/game/account_security/bind:create_unbind_request", {
        "app_id": APP_ID, "access_token": token, "identity_token": identity_token,
    })


def cancel_request(token):
    """Option 5 : CANCEL BIND REQUEST"""
    return _garena("/game/account_security/bind:cancel_request",
                   {"app_id": APP_ID, "access_token": token})


# --------------------------------------------------------------------------
# tokens
# --------------------------------------------------------------------------
def eat_to_token(user_input):
    """Option 6 : EAT -> ACCESS TOKEN"""
    user_input = (user_input or "").strip()
    if not user_input:
        return _fail("Please paste an EAT token or a full EAT URL")

    eat = user_input
    if "http" in user_input or "?" in user_input:
        q = urllib.parse.parse_qs(urllib.parse.urlparse(user_input).query)
        eat = (q.get("eat") or q.get("access_token") or [None])[0]
    if not eat:
        return _fail("No EAT token found in the given input")

    url = f"{OTRSS}?access_token={urllib.parse.quote(eat)}"
    try:
        r = _request("GET", url, headers={"User-Agent": BROWSER_UA},
                     timeout=TIMEOUT, allow_redirects=True)
    except Exception as e:
        return _fail(f"Network error: {e}")

    q = urllib.parse.parse_qs(urllib.parse.urlparse(r.url).query)
    at = (q.get("access_token") or [None])[0]
    if not at:
        return _fail("Access token not found - the EAT may be expired or invalid")

    def g(k, d=""):
        return (q.get(k) or [d])[0]

    return {
        "ok": True, "error": None,
        "access_token": at,
        "player": {"uid": g("account_id") or "-",
                   "nickname": urllib.parse.unquote(g("nickname")) or "-",
                   "region": g("region") or "-"},
    }


def revoke_token(token):
    """Option 7 : REVOKE ACCESS TOKEN"""
    try:
        p = player_info(token)
    except Exception:
        p = {"valid": False}
    if not p.get("valid"):
        return _fail("Token is already invalid, expired or revoked")

    url = f"{OAUTH}/oauth/logout?access_token={urllib.parse.quote(token)}&refresh_token={REFRESH_TOKEN}"
    try:
        r = _request("GET", url, headers={"User-Agent": BROWSER_UA}, timeout=TIMEOUT)
    except Exception as e:
        return _fail(f"Network error: {e}")

    ok = r.status_code == 200 and "error" not in r.text.lower()
    return {
        "ok": ok,
        "error": None if ok else "Server responded with an error while revoking",
        "http": r.status_code,
        "player": {"uid": p.get("uid") or "-", "nickname": p.get("nickname") or "-",
                   "region": p.get("region") or "-"},
        "raw": r.text[:1000],
    }


def ban_account(token):
    """Option 12 : ACCESS TOKEN -> BAN

    Sends the (already held) access token to the ban endpoint used by the
    original CLI. The caller must confirm ownership / intent in the UI.
    """
    token = str(token or "").strip()
    if not token:
        return _fail("Access token cannot be empty")

    url = f"https://toji-api-jwt.vercel.app/ban?token={urllib.parse.quote(token)}"
    try:
        r = _request("GET", url, headers={"User-Agent": BROWSER_UA}, timeout=30)
    except Exception as e:
        return _fail(f"Network error: {e}")

    body = (r.text or "").strip()
    parsed = None
    try:
        parsed = r.json()
    except Exception:
        parsed = None

    ok = r.status_code == 200
    err = None
    if not ok:
        err = f"HTTP {r.status_code}"
    elif isinstance(parsed, dict) and (parsed.get("error") or parsed.get("result") not in (None, 0)):
        err = str(parsed.get("error") or f"result code {parsed.get('result')}")

    return {
        "ok": ok and err is None,
        "error": err,
        "http": r.status_code,
        "data": parsed,
        "raw": body[:2000],
        "message": "Ban request accepted by the upstream service" if not err else err,
    }


def platform_binds(token):
    """Option 9 : CHECK BOUND ACCOUNTS (platform binds)"""
    try:
        r = _request("GET", f"{OAUTH}/bind/app/platform/info/get",
                     params={"access_token": token}, headers=_hdr(), timeout=TIMEOUT)
    except Exception as e:
        return _fail(f"Network error: {e}")

    d = _json(r)
    if not isinstance(d, dict):
        return _fail(f"Unrecognized response (HTTP {r.status_code})", raw=r.text[:500])

    bound = d.get("bounded_accounts") or []
    avail = d.get("available_platforms") or []
    name = lambda i: _m.PLATFORM_MAP.get(i, f"Unknown ({i})")

    api_err = d.get("error") or d.get("error_code") or None
    return {
        "ok": r.status_code == 200 and not api_err,
        "error": (f"HTTP {r.status_code}" if r.status_code != 200 else api_err),
        "bound": [name(i) for i in bound],
        "available": [name(i) for i in avail],
        "raw": r.text[:2000],
    }


# --------------------------------------------------------------------------
# MajorLogin (JWT) + login history  -- reuses main.py helpers
# --------------------------------------------------------------------------
def major_login(token, region=None):
    """Resolve open_id, then run MajorLogin -> (jwt, meta, server_url)."""
    o_id, p_hint = _m._resolve_open_id(token)
    if not o_id:
        return None, "Could not resolve Open ID - the token is likely invalid or expired"

    if not region:
        try:
            region = player_info(token).get("region") or ""
        except Exception:
            region = ""
    region = (region or "BD").upper()

    ml, err = _m._major_login_ob56(token, o_id, platform=p_hint, region=region)
    if not ml or not ml.get("jwt"):
        return None, err or "MajorLogin failed"

    ml["meta"] = _m._decode_jwt_meta(ml["jwt"])
    return ml, None


def access_to_jwt(token):
    """Option 10 : ACCESS TOKEN -> JWT"""
    if not token or not token.strip():
        return _fail("Access token cannot be empty")
    ml, err = major_login(token)
    if err:
        return _fail(err)
    return {
        "ok": True, "error": None,
        "jwt": ml["jwt"],
        "platform": ml.get("platform"),
        "region": ml.get("region"),
        "server_url": ml.get("server_url"),
        "meta": ml.get("meta") or {},
    }


def login_history(token):
    """Option 8 : GET LOGIN HISTORY"""
    if not token or not token.strip():
        return _fail("Token cannot be empty")

    jwt_token, srv, region, meta = None, "", "BD", {}

    if token.startswith("ey") and "." in token:
        jwt_token = token
        meta = _m._decode_jwt_meta(jwt_token)
        region = meta.get("region", "BD")
    else:
        ml, err = major_login(token)
        if err:
            return _fail(err)
        jwt_token = ml["jwt"]
        srv = ml.get("server_url", "")
        region = ml.get("region", "BD")
        meta = ml.get("meta") or {}

    base_url = _m._client_url_for_region(region, srv)
    host = urllib.parse.urlparse(base_url).hostname or "clientbp.ppmainecoonghj.com"

    headers = {
        "Authorization": f"Bearer {jwt_token}",
        "X-Unity-Version": _m.UNITY_VERSION,
        "X-GA": "v1 1",
        "X-GA-SV": str(int(datetime.now().timestamp())),
        "ReleaseVersion": _m.OB_VERSION,
        "Content-Type": "application/x-www-form-urlencoded",
        "User-Agent": _m.UNITY_USER_AGENT,
        "Accept": "*/*",
        "Host": host,
        "Connection": "Keep-Alive",
    }

    try:
        r = _request("POST", f"{base_url}/GetLoginHistory", headers=headers,
                     data=_m.enc(b""), timeout=LONG_TIMEOUT)
    except Exception as e:
        return _fail(f"Connection error: {e}")

    if r.status_code != 200:
        return _fail(f"History request failed (HTTP {r.status_code})")

    try:
        content = _m.dec(r.content)
    except Exception:
        content = r.content

    records = _m.parse_history_protobuf(content)
    rows = []
    for i, rec in enumerate(records, 1):
        ts = rec.get("ts", 0)
        try:
            when = datetime.fromtimestamp(ts).strftime("%Y-%m-%d %H:%M:%S")
        except Exception:
            when = "Invalid timestamp"
        rows.append({
            "n": i, "ts": ts, "when": when,
            "device": rec.get("dev", "Unknown device"),
            "arch": rec.get("arch", "Unknown architecture"),
            "ram": rec.get("ram", 0),
        })

    return {
        "ok": True, "error": None,
        "player": {k: (meta.get(k) or "-") for k in ("name", "uid", "platform", "region")},
        "host": host, "region": region,
        "records": rows,
        "count": len(rows),
    }
