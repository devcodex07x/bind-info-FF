# DC BIND TOOL — Web Edition + Native Android App

Professional **3D glassmorphism** web panel + native Flutter Android app (no WebView)
for the original `BIND-INFO-FF` CLI, controlled in real time from the admin panel.

Developer: **Dev CODEX** · Telegram: **[@CODEXX01](https://t.me/CODEXX01)**

<!-- one-click deploy buttons -->
[![Deploy to Render](https://render.com/images/deploy-to-render-button.svg)](https://render.com/deploy?repo=https://github.com/devcodex07x/bind-info-FF)
[![Deploy on Railway](https://railway.com/button.svg)](https://railway.com/new/template?template=https://github.com/devcodex07x/bind-info-FF)
[![Deploy to Koyeb](https://www.koyeb.com/static/images/deploy/button.svg)](https://app.koyeb.com/deploy?type=git&repository=github.com/devcodex07x/bind-info-FF&branch=master&name=dc-bind-tool&builder=buildpack&run_command=gunicorn+app:app+--workers+1+--threads+8+--timeout+120+--bind+0.0.0.0:$PORT)
[![Deploy with Vercel](https://vercel.com/button)](https://vercel.com/new/clone?repository-url=https://github.com/devcodex07x/bind-info-FF)

[![Download Android APK](https://img.shields.io/badge/Download-Android%20APK%20(v1.0.0)-7c5cff?style=for-the-badge&logo=android&logoColor=white)](https://github.com/devcodex07x/bind-info-FF/releases/latest)
[![GitHub Release](https://img.shields.io/github/v/release/devcodex07x/bind-info-FF?style=for-the-badge&logo=github)](https://github.com/devcodex07x/bind-info-FF/releases/latest)

> **One-click deploy:** Render (Blueprint, `render.yaml`), Railway (`Procfile`), Koyeb
> (buildpack) and Vercel buttons are above. After the first deploy, open `/admin` and
> log in with the `ADMIN_USER` / `ADMIN_PASS` you set in the platform's environment
> variables (see the deploy steps below).

All **12 menu functions** from `main.py` are available in the browser and in the
native Android app, backed by the same engine — `main.py` itself is **never modified**;
the web layer imports and reuses its crypto, protobuf and login helpers.

---

## Pages

| Route | What it is |
|---|---|
| `/` | Landing page — rotating 3D cube, live telemetry, feature grid, workflow, about |
| `/tools` | Tool workspace — searchable rail, guided multi-step forms, live result console |
| `/admin` | **Admin console** (login required) — full control of the site |
| `/maintenance` | Public maintenance page (only while maintenance mode is ON) |
| `/api/ping` | Realtime health / latency / uptime (drives every live widget) |
| `POST /api/*` | One JSON endpoint per CLI menu function |

Bottom dock navigation (Home · Tools · Status · About) on every page, plus the top glass
navbar. Both layouts are built separately — mobile (≤900 px / ≤640 px / ≤420 px) and
desktop never share the same rules.

---

## Local run

```bash
pip install -r requirements.txt
python app.py            # http://127.0.0.1:8080
```

Port comes from `$PORT` (set automatically on Railway / Render).

On the **first run** a `.env` file is created with generated secrets and the admin
password is printed in the console. Copy `.env.example` to `.env` to set your own
values before the first run.

---

## Admin console

Open **`/admin`** (the link only appears in the navbar after you sign in).

* **Credentials live only in `.env`** — `ADMIN_USER` / `ADMIN_PASS`. They are
  git-ignored, never rendered into HTML, and never returned by any API.
* **Session**: httpOnly + `SameSite=Lax` signed cookie, 12 hours, rotates on login.
* **CSRF**: every state-changing call needs a per-session token (`X-CSRF-Token`).
* **Login lockout**: 5 wrong passwords = 5 minute lockout per IP.
* **Audit**: every admin action is written to the live request log.

### What you can control

| Tab | Control |
|---|---|
| Overview | uptime, request / API / error counters, per-tool usage bars, runtime summary |
| Branding | brand mark, site title, tagline, hero headline, developer name, Telegram, version, footer note |
| Appearance | 9 colour tokens with live preview + revert (applied site-wide instantly) |
| Tools | enable / disable any of the 12 functions (disabled = hidden from the rail **and** API returns 403) |
| Security | API mode (open / same-origin / strict), rate limit, extra allowed origins, danger-zone reset |
| Maintenance | global 503 switch + visitor message, owner block and live counters toggles |
| App control | **app lock** (mirrors maintenance — website 503 + animated lock screen in the app), **online update** (version, APK URL, message, force) pushed to the Android app in real time |
| Account | change the admin password (written straight into `.env`), extend session |
| Logs | live request table — time, path, status, ms, tool, IP |

Everything is saved with one **Save changes** button (bottom bar), with unsaved-change
tracking, discard and a factory reset.

---

## API protection ("nobody can use my API")

Requests to `/api/*` are checked in this order:

1. **`Sec-Fetch-Site: cross-site`** → blocked (any other website embedding your API)
2. **`Origin`** header must equal this deployment (or a whitelisted origin) → else 403
3. **opaque `Origin: null`** → blocked (sandboxed iframes)
4. **`Referer` origin** must belong to this deployment → else 403
5. **`strict` mode only**: clients with *no* Origin and *no* Sec-Fetch-Site
   (curl, scripts, other servers) are blocked — `/api/ping` stays exempt so
   Railway / Render health checks keep working
6. **Per-IP rate limit** (default 120 req/min, configurable in the panel)

Add a partner site with **Security → Extra allowed origins**, or set `SITE_URL` /
`ALLOWED_ORIGINS` as environment variables.

---

## Deploy · Railway

1. Push this folder to a GitHub repository.
2. On [railway.app](https://railway.app) → **New Project → Deploy from GitHub repo.**
3. Railway detects `Procfile` + `requirements.txt` automatically.
4. **Variables** → add `ADMIN_USER`, `ADMIN_PASS`, `SECRET_KEY` (deployment env vars
   win over `.env` at boot, so the login stays stable across restarts).
5. Settings → Networking → generate a domain. Done.

Start command (already in `Procfile`):

```
gunicorn app:app --workers 1 --threads 8 --timeout 120 --bind 0.0.0.0:$PORT
```

## Deploy · Render

1. Push to GitHub.
2. On [render.com](https://render.com) → **New → Blueprint** → pick the repo.
3. `render.yaml` is picked up automatically (health check = `/api/ping`).
   It creates `ADMIN_USER`, `ADMIN_PASS`, `SECRET_KEY` and `SITE_URL` as
   dashboard-only variables — fill `ADMIN_PASS` in before the first deploy.
4. Or create a **Web Service** manually:
   - Build: `pip install -r requirements.txt`
   - Start: `gunicorn app:app --workers 1 --threads 8 --timeout 120 --bind 0.0.0.0:$PORT`

> **Why one worker?** the request log, counters, rate limiter and login lockout are
> in-memory, so a single worker keeps them globally exact for the admin console.
> The workload is I/O bound (waiting on Garena), so `--threads 8` gives plenty of
> concurrency. If you raise `--workers`, those numbers become per-worker and the
> admin log only shows the worker that served the request.

## Deploy · Koyeb

1. Click the **Deploy to Koyeb** button at the top of this page (it prefills the
   repository, branch and buildpack builder).
2. Builder: **Buildpack** · Run command:
   `gunicorn app:app --workers 1 --threads 8 --timeout 120 --bind 0.0.0.0:$PORT`
3. Add environment variables `ADMIN_USER`, `ADMIN_PASS`, `SECRET_KEY` (optional:
   `SITE_URL`) — set the service port to `8000` (or match `$PORT`).
4. Open the Koyeb URL + `/admin` and log in.

## Deploy · Vercel

1. Click the **Deploy with Vercel** button at the top of this page and pick the repo.
2. Add environment variables `ADMIN_USER`, `ADMIN_PASS`, `SECRET_KEY`.
3. Open `https://<your-project>.vercel.app/admin`.

> Vercel runs serverless functions on a read-only filesystem, so admin edits that
> must be written back to `config.json` (theme, branding, maintenance lock) are not
> persisted there. For the full live admin panel + app control use **Render**,
> **Railway** or **Koyeb** — all three keep a normal writable app folder.

---

## Android app (native · no WebView)

* Source code: [`app/`](app/) (Flutter).
* Download the latest APK from **[Releases](https://github.com/devcodex07x/bind-info-FF/releases/latest)**.
* Server URL is baked into `app/lib/core/server_config.dart` (`kServerUrl`) — the
  app auto-connects on launch, nothing to paste in Settings.
* **Admin → App control** drives the app in real time (5s poll on `/api/app-config`):
  * **Online update** — animated update dialog (version, APK URL, message, force).
  * **App lock** — maintenance switch shows an animated lock screen in the app
    (and returns 503 on the website).
  * **Disabled tools** — locked tools appear greyed with a lock icon.
  * **Branding** — tool name, developer and Telegram update live in the app.
* Rebuild the APK:

```bash
cd app
flutter pub get
flutter build apk --debug
```

---

## API reference

Every endpoint takes JSON and returns `{ ok, error, ... }`.

| Method | Endpoint | Body |
|---|---|---|
| GET | `/api/ping` | — |
| GET/POST | `/api/owner` | — |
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

## File map

```
BIND-INFO-FF/
├── main.py                 original CLI — untouched
├── MajoRLogin_pb2.py       protobuf (CLI)
├── MajorLoginRes_pb2.py    protobuf (shared)
├── bind_engine.py          dict-returning backend, reuses main.py helpers
├── app.py                  Flask routes + guards (origin, rate limit, maintenance)
├── admin.py                admin console blueprint (auth, CSRF, config API)
├── config.py               .env + config.json runtime settings
├── runtime.py              counters, request log, rate limiter, login lockout
├── config.json             runtime settings written by the admin panel
├── requirements.txt        runtime deps (Procfile / Render use this)
├── .env                    secrets — GIT-IGNORED (see .env.example)
├── Procfile                Railway / Render start command
├── render.yaml             Render blueprint
├── README.md
├── templates/
│   ├── base.html           layout · SVG icon sprite · navbar · bottom dock
│   ├── index.html          landing page
│   ├── tools.html          tool workspace
│   ├── admin.html          admin console (login + dashboard)
│   └── maintenance.html    public maintenance page
└── static/
    ├── css/style.css       3D glassmorphism design system + mobile/desktop splits
    └── js/
        ├── main.js         clock, live telemetry, tilt, toasts, nav
        ├── tools.js        tool definitions + guided step runner
        └── admin.js        console tabs, stats, config editor, theme preview
```

> `requirements.txt.txt` was the original file name; `requirements.txt` is the one
> used by the deploy targets.

---

## Notes

* TLS verification is on by default (a retry without verification happens only if
  the endpoint's certificate chain fails).
* Tokens are never written to disk — every request is stateless.
* **Access → Ban** requires an explicit acknowledgement checkbox and can be switched
  off entirely from Admin → Tools.
* Mobile inputs are pinned to `font-size: 16px` with `maximum-scale=1` so the browser
  never zooms a field to full screen; desktop keeps the compact sizing.
* DC BIND TOOL · Developer: Dev CODEX · https://t.me/CODEXX01
