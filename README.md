<div align="center">

<img src="assets/banner.svg" alt="DC BIND TOOL — Website + Native Android App" width="100%"/>

<br/>

<!-- ============================ BADGES ============================ -->
<a href="https://github.com/devcodex07x/bind-info-FF/releases/latest">
  <img src="https://img.shields.io/github/v/release/devcodex07x/bind-info-FF?style=for-the-badge&logo=github&label=Release&color=7c5cff" alt="Latest Release"/>
</a>
<a href="https://github.com/devcodex07x/bind-info-FF/releases/download/v1.0.0/app-debug.apk">
  <img src="https://img.shields.io/badge/Download-Android%20APK-3ddc84?style=for-the-badge&logo=android&logoColor=white" alt="Download APK"/>
</a>
<a href="https://github.com/devcodex07x/bind-info-FF">
  <img src="https://img.shields.io/github/license/devcodex07x/bind-info-FF?style=for-the-badge&label=Open%20Source&color=3dffb5" alt="Open Source"/>
</a>
<img src="https://img.shields.io/badge/Python-3.10+-3776AB?style=for-the-badge&logo=python&logoColor=white" alt="Python"/>
<img src="https://img.shields.io/badge/Flask-3.x-0b1026?style=for-the-badge&logo=flask&logoColor=white" alt="Flask"/>
<img src="https://img.shields.io/badge/Flutter-Android-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter"/>

<br/><br/>

<!-- ============================ DEPLOY BUTTONS ============================ -->
<h3>🚀 One-Click Deploy</h3>

<a href="https://render.com/deploy?repo=https://github.com/devcodex07x/bind-info-FF">
  <img src="https://render.com/images/deploy-to-render-button.svg" alt="Deploy to Render" height="42"/>
</a>
&nbsp;
<a href="https://railway.com/new/template?template=https://github.com/devcodex07x/bind-info-FF">
  <img src="https://railway.com/button.svg" alt="Deploy on Railway" height="42"/>
</a>
&nbsp;
<a href="https://app.koyeb.com/deploy?type=git&repository=github.com/devcodex07x/bind-info-FF&branch=master&name=dc-bind-tool&builder=buildpack&run_command=gunicorn+app:app+--workers+1+--threads+8+--timeout+120+--bind+0.0.0.0:$PORT">
  <img src="https://www.koyeb.com/static/images/deploy/button.svg" alt="Deploy to Koyeb" height="42"/>
</a>
&nbsp;
<a href="https://vercel.com/new/clone?repository-url=https://github.com/devcodex07x/bind-info-FF">
  <img src="https://vercel.com/button" alt="Deploy with Vercel" height="42"/>
</a>

<br/><br/>

**Developer: [Dev CODEX](https://t.me/CODEXX01) · Telegram: [@CODEXX01](https://t.me/CODEXX01)**

</div>

---

## Table of Contents

- [Preview](#preview)
- [Why DC BIND TOOL](#why-dc-bind-tool)
- [Architecture](#architecture)
- [Quick Start (Local)](#quick-start-local)
- [Environment Variables](#environment-variables)
- [Deploy Guide](#deploy-guide)
  - [Render (Recommended)](#render-recommended)
  - [Railway](#railway)
  - [Koyeb](#koyeb)
  - [Vercel](#vercel)
- [Admin Panel Guide](#admin-panel-guide)
- [Android App Guide](#android-app-guide)
- [Publishing an App Update](#publishing-an-app-update)
- [API Reference](#api-reference)
- [Security](#security)
- [Project Structure](#project-structure)
- [Troubleshooting](#troubleshooting)
- [Notes and Credits](#notes-and-credits)

---

## Preview

<div align="center">
  <img src="assets/preview.svg" alt="DC BIND TOOL website and Android app preview" width="100%"/>
</div>

<p align="center"><i>3D glassmorphism website + native Flutter Android app (no WebView) — both driven by one admin panel.</i></p>

---

## Why DC BIND TOOL

| | Feature | Details |
|---|---|---|
| 🧩 | **12 Account Tools** | Bind info, bind email, unbind, change email, cancel, EAT, revoke, history, platforms, JWT, owner, ban |
| 🎛️ | **Full Admin Control** | Branding, theme, tools, security, maintenance, app updates — one click Save, live everywhere |
| 📡 | **Real-Time App Control** | App polls `/api/app-config` every **5 seconds** — lock, update, disabled tools, branding apply with **no restart** |
| 🔄 | **Online Update System** | Publish version + APK URL + changelog + force flag → animated update dialog inside the app |
| 🔒 | **Maintenance Lock** | Flip one switch → website returns **503** + app shows an **animated lock screen** instantly |
| 📱 | **Native Android App** | Flutter UI, no WebView — server URL baked into the APK, connects automatically on launch |
| 🎨 | **3D Glassmorphism UI** | Dark neon theme, glass dock, animated blobs, fully responsive mobile + desktop |
| 🛡️ | **Hardened API** | Origin guard, CSRF tokens, per-IP rate limit, login lockout, maintenance gate |
| 🔓 | **Open Source** | Full website + app source in this repository under Releases and `master` branch |

---

## Architecture

<div align="center">
  <img src="assets/architecture.svg" alt="Real-time control architecture" width="100%"/>
</div>

```
Admin Panel (/admin)
   │  POST /admin/api/config   (session + CSRF)
   ▼
config.json ──► /api/app-config (GET, always open)
   │
   ├──► Website pages ──► maintenance ON = 503 page · branding/theme live
   └──► Android App  ──► 5s poll: lock screen · update dialog · disabled tools · branding
```

---

## Quick Start (Local)

### Requirements
- Python **3.10+**
- Flutter **3.19+** (only if you want to build the Android app)

### Run the website

```bash
# 1. install dependencies
pip install -r requirements.txt

# 2. start the server
python app.py
# open http://127.0.0.1:8080   (or the port printed in console)
```

Or run with gunicorn exactly like production:

```bash
gunicorn app:app --workers 1 --threads 8 --timeout 120 --bind 0.0.0.0:8099
```

### First run

On the first run a `.env` file is created automatically with generated secrets and the
admin password is printed in the console. Copy `.env.example` to `.env` before the first
run if you want to choose your own credentials instead:

```bash
cp .env.example .env
# edit ADMIN_USER / ADMIN_PASS / SECRET_KEY
```

Open **`/admin`** → log in → everything is controlled from there.

> `main.py` (the original CLI) is **never modified** — the web layer imports and reuses
> its crypto, protobuf and login helpers.

---

## Environment Variables

Set these in your hosting dashboard (Render / Railway / Koyeb / Vercel) or in `.env` locally.

| Variable | Required | Description |
|---|:---:|---|
| `ADMIN_USER` | ✅ | Admin panel username (default `admin`) |
| `ADMIN_PASS` | ✅ | Admin panel password — **set this in the dashboard** |
| `SECRET_KEY` | ✅ | Flask session signing key (long random string) |
| `SITE_URL` | ➖ | Public URL, e.g. `https://dc-bind-tool.up.railway.app` (used by origin guard) |
| `ALLOWED_ORIGINS` | ➖ | Extra comma-separated origins allowed to call the API |
| `API_MODE` | ➖ | `open` · `same-origin` (default) · `strict` — env wins over panel |
| `PORT` | ➖ | Port to bind (platforms set this automatically) |

> **Never commit `.env`** — it is git-ignored. On hosting platforms use the dashboard
> variables instead.

---

## Deploy Guide

All four buttons are at the top of this README. **Render** is recommended (comes with
`render.yaml` blueprint + health check). Railway and Koyeb also support the full writable
admin panel.

### Render (Recommended)

1. Click **Deploy to Render** at the top (or [open Render Blueprint](https://render.com/deploy?repo=https://github.com/devcodex07x/bind-info-FF)).
2. Sign in with GitHub and pick the repo `devcodex07x/bind-info-FF`.
3. `render.yaml` is detected automatically:
   - Runtime: Python
   - Build: `pip install -r requirements.txt`
   - Start: `gunicorn app:app --workers 1 --threads 8 --timeout 120 --bind 0.0.0.0:$PORT`
   - Health check: `/api/ping`
4. Fill the dashboard-only variables:
   - `ADMIN_PASS` ← **required**
   - `SECRET_KEY` ← **required** (random long string)
   - `SITE_URL` ← optional, set after first deploy to `https://<your-service>.onrender.com`
5. Wait for deploy → open `https://<your-service>.onrender.com/admin` → log in → save config.
6. **Connect the app:** edit `app/lib/core/server_config.dart` → `kServerUrl = 'https://<your-service>.onrender.com'` → rebuild APK and upload to a new Release.

### Railway

1. Click **Deploy on Railway** at the top (or [open Railway](https://railway.com/new/template?template=https://github.com/devcodex07x/bind-info-FF)).
2. Sign in with GitHub → choose **Deploy from GitHub repo** → `devcodex07x/bind-info-FF`.
3. Railway auto-detects `Procfile` + `requirements.txt`:
   ```
   web: gunicorn app:app --workers 1 --threads 8 --timeout 120 --bind 0.0.0.0:$PORT
   ```
4. **Variables** → add `ADMIN_USER`, `ADMIN_PASS`, `SECRET_KEY` (optional `SITE_URL`).
5. **Settings → Networking → Generate Domain** → copy the `https://...up.railway.app` URL.
6. Open `<your-url>/admin` → log in. Done.

### Koyeb

1. Click **Deploy to Koyeb** at the top (prefills repo, branch `master`, name `dc-bind-tool`, buildpack builder).
2. Confirm settings:
   - Builder: **Buildpack**
   - Run command: `gunicorn app:app --workers 1 --threads 8 --timeout 120 --bind 0.0.0.0:$PORT`
   - Port: `8000` (or match the `PORT` env Koyeb provides)
   - Health check path: `/api/ping`
3. Add environment variables `ADMIN_USER`, `ADMIN_PASS`, `SECRET_KEY` (optional `SITE_URL`).
4. Deploy → open `https://<your-app>.koyeb.app/admin` → log in.

### Vercel

1. Click **Deploy with Vercel** at the top (or [open Vercel clone](https://vercel.com/new/clone?repository-url=https://github.com/devcodex07x/bind-info-FF)).
2. Import the repository and add environment variables `ADMIN_USER`, `ADMIN_PASS`, `SECRET_KEY`.
3. Deploy → open `https://<your-project>.vercel.app/admin`.

> ⚠️ **Vercel note:** Vercel runs serverless functions on a read-only filesystem. Admin
> edits that must be written back to `config.json` (theme, branding, maintenance lock,
> app updates) are **not persisted** there. For the full live admin control use
> **Render**, **Railway** or **Koyeb** — all three keep a normal writable app folder.

### ✅ After deploy checklist

- [ ] Open `https://<your-domain>/` — website loads with **DC BIND TOOL** branding
- [ ] Open `https://<your-domain>/api/ping` — returns `{"ok": true, ...}`
- [ ] Log in at `/admin` with your dashboard credentials
- [ ] Go to **Admin → App control** and confirm the Live branding values look right
- [ ] Put your public URL into `app/lib/core/server_config.dart` and rebuild the APK
- [ ] (Optional) set `SITE_URL` to your domain and redeploy so the origin guard trusts it

---

## Admin Panel Guide

Open **`/admin`** (link appears in the navbar after you sign in).

| Tab | What you control |
|---|---|
| **Overview** | Uptime, request / API / error counters, per-tool usage bars |
| **Branding** | Brand mark, site title, tagline, hero headline, developer name, Telegram, version, footer note |
| **Appearance** | 9 colour tokens with live preview + revert (applied site-wide instantly) |
| **Tools** | Enable / disable any of the 12 functions (disabled = hidden in rail **and** API returns 403 in website + app) |
| **Security** | API mode (open / same-origin / strict), rate limit, extra allowed origins, danger-zone reset |
| **Maintenance** | Global 503 switch + visitor message, owner block and live counters toggles |
| **App control** | App lock (mirrors maintenance) + online update (version, APK URL, message, force) |
| **Account** | Change admin password (written into `.env`), extend session |
| **Logs** | Live request table — time, path, status, ms, tool, IP |

**How to save:** change any field → click **Save changes** in the bottom bar. Unsaved
changes are tracked; discard or factory-reset from the same bar.

**Admin security:** credentials live only in `.env`, session cookie is httpOnly +
SameSite=Lax for 12 h, every state-changing call needs a per-session CSRF token,
5 wrong password attempts trigger a 5-minute lockout, and every action is recorded in
the live request log.

---

## Android App Guide

### Download & install

- **Latest APK:** [Releases → v1.0.0 → `app-debug.apk`](https://github.com/devcodex07x/bind-info-FF/releases/download/v1.0.0/app-debug.apk)
- Or install with ADB:

```bash
adb install -r app-debug.apk
```

### Auto-connect (no manual setup)

The server URL is **baked into the APK** in one file:

```
app/lib/core/server_config.dart
```

```dart
const String kServerUrl = 'http://127.0.0.1:8099';
```

- Change that single line to your deployed URL (e.g. `https://dc-bind-tool.up.railway.app`)
  and rebuild → the app connects automatically on launch.
- Optional build-time override: `--dart-define=SERVER=https://your-domain`.
- Settings screen only shows the baked-in URL and a **Test connection** button —
  there is no manual URL entry.

> 📌 `127.0.0.1` points to the phone itself. Use your **public https URL** (or LAN IP
> like `http://192.168.x.x:8099` for same-network testing) so the phone can reach the server.

### Build the app

```bash
cd app
flutter pub get
flutter build apk --debug     # debug APK  → build/app/outputs/flutter-apk/app-debug.apk
flutter build apk --release   # release APK (needs signing for Play distribution)
```

### Live controls from admin panel

The app polls `GET /api/app-config` every **5 seconds**:

| Admin change | App reaction (no restart) |
|---|---|
| **Maintenance → ON** (or App control → App lock) | Full-screen animated lock screen; lifts automatically on unlock |
| **App control → Online update** enabled with higher version | Animated update dialog with version chip, changelog, download button |
| Force update ON | Dialog cannot be dismissed (no close / back blocked) |
| **Tools → disable a tool** | Tool chip greyed with lock icon + line-through; tapping shows "Locked" toast |
| **Branding** fields changed | Home, About, drawer and splash name/developer/Telegram update live |

> The app never opens the website inside a WebView — all functions are native Flutter
> screens calling the JSON API directly.

---

## Publishing an App Update

1. **Change the server URL if needed** → `app/lib/core/server_config.dart` (`kServerUrl`).
2. **Bump the version** in `app/pubspec.yaml` (e.g. `version: 1.1.0+2`) and build:
   ```bash
   cd app
   flutter build apk --debug    # or --release
   ```
3. **Upload the APK** to GitHub Releases:
   ```bash
   gh release create v1.1.0 app/build/app/outputs/flutter-apk/app-debug.apk \
     --repo devcodex07x/bind-info-FF \
     --title "DC BIND TOOL v1.1.0" \
     --notes "What's new..."
   ```
   Copy the asset's direct URL (or use
   `https://github.com/devcodex07x/bind-info-FF/releases/latest/download/app-debug.apk`).
4. **Admin → App control → Online update:**
   - Enable **Online update**
   - **New version:** higher than the app's current version (e.g. `1.1.0`; app build is `1.0.0`)
   - **APK download URL:** the direct `.apk` link
   - **What's new message:** changelog shown in the dialog
   - **Behaviour:** toggle "Force update" if users must not skip it
5. Click **Save changes** → open any installed app → within **5 seconds** the update
   dialog appears → **Download update** opens the link in the system browser.

> The version must be **greater** than the app's `App.appVersion` (currently `1.0.0`)
> or the dialog won't show. Use dotted numbers like `1.0.1`, `1.1.0`, `2.0.0`.

---

## API Reference

Every endpoint takes JSON and returns `{ ok, error, ... }`.

| Method | Endpoint | Body |
|---|---|---|
| GET | `/api/ping` | — |
| GET/POST | `/api/owner` | — |
| GET | `/api/app-config` | — (live wire for the Android app) |
| POST | `/api/bind-info` | `token` |
| POST | `/api/email/send-otp` | `token`, `email`, `region?` |
| POST | `/api/email/verify-otp` | `token`, `email`, `otp` |
| POST | `/api/email/create-bind` | `token`, `email`, `verifier_token`, `sec_code` |
| POST | `/api/identity/verify` | `token`, `email`, `otp` **or** `code` |
| POST | `/api/email/unbind` | `token`, `identity_token` |
| POST | `/api/email/rebind` | `token`, `new_email`, `identity_token`, `verifier_token?`, `new_otp?` |
| POST | `/api/email/cancel` | `token` |
| POST | `/api/eat` | `input` (EAT token or full URL) |
| POST | `/api/revoke` | `token` |
| POST | `/api/history` | `token` (access token **or** game JWT) |
| POST | `/api/platforms` | `token` |
| POST | `/api/jwt` | `token` |
| POST | `/api/ban` | `token`, `ack: "1"` |

Admin API (session + CSRF required): `GET/POST /admin/api/config`,
`POST /admin/api/reset`, `POST /admin/api/password`, `POST /admin/api/session`,
`GET /admin/api/stats`.

---

## Security

Requests to `/api/*` are checked in this order:

1. **`Sec-Fetch-Site: cross-site`** → blocked (any other website embedding your API)
2. **`Origin`** must equal this deployment (or a whitelisted origin) → else 403
3. **Opaque `Origin: null`** → blocked (sandboxed iframes)
4. **`Referer` origin** must belong to this deployment → else 403
5. **`strict` mode only:** clients with *no* Origin and *no* Sec-Fetch-Site (curl,
   scripts, other servers) are blocked — `/api/ping` stays exempt for health checks
6. **Per-IP rate limit** (default 120 req/min, configurable in the panel)

`/api/ping` and `/api/app-config` stay reachable during maintenance so the app can
render its lock screen and detect unlock. Add a partner site with **Security → Extra
allowed origins**, or set `SITE_URL` / `ALLOWED_ORIGINS` as environment variables.

---

## Project Structure

```
BIND-INFO-FF/
├── main.py                    original CLI — untouched
├── MajoRLogin_pb2.py          protobuf (CLI)
├── MajorLoginRes_pb2.py       protobuf (shared)
├── bind_engine.py             dict-returning backend, reuses main.py helpers
├── app.py                     Flask routes + guards + /api/app-config
├── admin.py                   admin blueprint (auth, CSRF, config API)
├── config.py                  .env + config.json runtime settings (+ app_update)
├── runtime.py                 counters, request log, rate limiter, login lockout
├── config.json                runtime settings written by the admin panel
├── requirements.txt           runtime deps
├── .env                       secrets — GIT-IGNORED (see .env.example)
├── Procfile                   Railway / Koyeb start command
├── render.yaml                Render blueprint
├── assets/                    animated README graphics (SVG)
│   ├── banner.svg
│   ├── architecture.svg
│   └── preview.svg
├── templates/
│   ├── base.html              layout · SVG icon sprite · navbar · bottom dock
│   ├── index.html             landing page
│   ├── tools.html             tool workspace
│   ├── admin.html             admin console (login + dashboard + App control)
│   └── maintenance.html       public maintenance page
├── static/
│   ├── css/style.css          3D glassmorphism design system
│   └── js/
│       ├── main.js            clock, telemetry, tilt, toasts, nav
│       ├── tools.js           tool definitions + guided step runner
│       └── admin.js           tabs, stats, config editor, app control, lock mirror
└── app/                       native Flutter Android app (no WebView)
    ├── pubspec.yaml
    └── lib/
        ├── core/
        │   ├── server_config.dart   ← baked server URL (kServerUrl)
        │   ├── remote_config.dart   ← 5s poller for /api/app-config
        │   ├── app_state.dart
        │   ├── api_client.dart
        │   ├── tools.dart
        │   ├── status.dart
        │   └── events.dart
        ├── widgets/
        │   ├── glass.dart           glass cards, ambient background, buttons
        │   ├── lock_overlay.dart    animated lock screen
        │   └── update_dialog.dart   animated update dialog
        └── screens/
            ├── splash_screen.dart · shell_screen.dart (drawer)
            ├── home_screen.dart · tools_screen.dart
            ├── settings_screen.dart · about_screen.dart
            └── status_screen.dart · stage.dart · result_view.dart
```

---

## Troubleshooting

<details>
<summary><b>"Release not found" / APK download link issue</b></summary>

Use the exact links:

- Latest release page → <https://github.com/devcodex07x/bind-info-FF/releases/latest>
- Direct APK (v1.0.0) → <https://github.com/devcodex07x/bind-info-FF/releases/download/v1.0.0/app-debug.apk>

If you fork the repo, replace `devcodex07x/bind-info-FF` in the links with your
`OWNER/REPO`. Release assets appear only after a release is **published** (not draft)
with the APK attached.

</details>

<details>
<summary><b>App says server offline / can't connect</b></summary>

- `127.0.0.1` inside the APK means the phone itself — rebuild with your **public URL**
  (or LAN IP) in `app/lib/core/server_config.dart`.
- Open `https://<your-domain>/api/ping` in a browser — it must return `{"ok": true}`.
- If using `strict` API mode, make sure the app's Origin matches your domain
  (`SITE_URL` set on the server).

</details>

<details>
<summary><b>Update dialog doesn't appear in the app</b></summary>

- **Online update** must be enabled and saved in **Admin → App control**.
- **New version** must be higher than the installed app version (e.g. `1.0.1` > `1.0.0`).
- APK URL must be a direct link ending in `.apk`.
- Wait up to 5 seconds (poll interval) — the app doesn't need a restart.

</details>

<details>
<summary><b>Lock screen stuck / website 503</b></summary>

Maintenance is ON. Turn it off in **Admin → Maintenance** or **Admin → App control**.
The app lifts the lock screen within 5 seconds automatically.

</details>

<details>
<summary><b>Admin panel changes don't save on Vercel</b></summary>

Vercel's filesystem is read-only. Use **Render**, **Railway** or **Koyeb** for persistent
admin edits (config.json writes).

</details>

---

## Notes and Credits

* TLS verification is on by default (a retry without verification happens only if the
  endpoint's certificate chain fails).
* Tokens are never written to disk — every request is stateless.
* **Access → Ban** requires an explicit acknowledgement checkbox and can be switched
  off entirely from Admin → Tools.
* Mobile inputs are pinned to `font-size: 16px` with `maximum-scale=1` so the browser
  never zooms a field to full screen; desktop keeps the compact sizing.
* `main.py`, `MajoRLogin_pb2.py` and `MajorLoginRes_pb2.py` are never modified by the
  web/app layers.

<div align="center">

### 💜 DC BIND TOOL

**Developer: Dev CODEX** · **Telegram: [@CODEXX01](https://t.me/CODEXX01)**

<a href="https://t.me/CODEXX01"><img src="https://img.shields.io/badge/Telegram-@CODEXX01-26A5E4?style=for-the-badge&logo=telegram&logoColor=white" alt="Telegram"/></a>
<a href="https://github.com/devcodex07x/bind-info-FF/releases/latest"><img src="https://img.shields.io/badge/Downloads-latest%20release-7c5cff?style=for-the-badge&logo=github&logoColor=white" alt="Downloads"/></a>

<sub>Open source · built with Flask + Flutter · 3D glassmorphism UI</sub>

</div>
