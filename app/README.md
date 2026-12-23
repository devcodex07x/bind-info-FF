# DC BIND TOOL — native Android app (Flutter)

Premium glassmorphism client for the BIND-INFO-FF server.
**No WebView, no website inside the app** — every screen is a native Flutter
widget that calls the Flask API directly (`POST /api/…` JSON + `Origin`
header, exactly like the site's `tools.js`).

```
lib/
  main.dart                     app entry + theme
  core/theme.dart               dark glass palette
  core/api_client.dart          HTTP + Origin header + timeouts + retries
  core/tools.dart               all 12 tools (steps, fields, endpoints)
  core/app_state.dart           server url (build default → saved) + nav
  core/status.dart              /api/ping poller + /api/owner cache
  core/events.dart              live request stream
  widgets/glass.dart            animated background, cards, buttons, toasts
  screens/splash_screen.dart    opening animation (hex mark + connect probe)
  screens/shell_screen.dart     three-line drawer + bottom dock
  screens/home_screen.dart      hero, live stats, quick actions, activity
  screens/tools_screen.dart     grouped rail + search
  screens/stage.dart            guided multi-step runner (the important one)
  screens/result_view.dart      result renderers (kv, tokens, tables, raw)
  screens/status_screen.dart    live status + request stream
  screens/about_screen.dart     owner details + app facts
  screens/settings_screen.dart  server URL / connection
```

---

## 1) Pehli baar build kaise karein (2 minute)

PC ya laptop par Flutter chahiye (ek baar install):
https://docs.flutter.dev/get-started/install

```bash
cd BIND-INFO-FF/app

# 1. platform folders (android/) generate karo — lib/ ko backup rakho
cp -r lib ../app_lib_backup
flutter create --project-name bindinfo --org com.devcodex .
rm -rf lib && mv ../app_lib_backup lib

# 2. dependencies
flutter pub get

# 3. APK
flutter build apk --release
```

APK milega: `build/app/outputs/flutter-apk/app-release.apk`

> **App ka naam badalna hai?** `android/app/src/main/AndroidManifest.xml`
> me `android:label="bindinfo"` ko `android:label="DC BIND TOOL"` kar do.

---

## 2) Server URL kaise set karein (2 tarike)

**Tarika A — app ke andar (aasan):**
Menu (teen lines) → **Server & connection** → live URL paste karo →
**Save & test**. Bas, app us server se connect ho jayega. Ye value device me
save rehti hai.

**Tarika B — APK me hi bake kar do (best):**

```bash
flutter build apk --release --dart-define=SERVER=https://your-site.up.railway.app
```

Site **live** hote hi app usi URL par chalega — admin panel se site live
karne ke baad koi code change nahi karna padta. Agar URL baad me badle to
sirf app ke **Settings** me nayi URL daal do.

---

## 3) Site ke saath mapping (sab same hai)

| App | Website |
|---|---|
| Bottom dock: Home / Tools / Status / About | bottom dock same |
| Hamburger (teen lines) → drawer | drawer |
| 4 rail groups: Account info / Bind actions / Tokens / Security | `tool_groups()` |
| 12 tools, same steps + same endpoints | `static/js/tools.js` |
| Ban tool = 2 steps + confirm switch (`ack=1`) | same |
| `/api/ping` har 5s, live status chip | realtime |
| Result: kv grid, token box, history table, raw JSON | `tools.js::R` |

API protection bhi waise hi kaam karta hai: app `Origin` header bhejta hai
(jo server allow karta hai), aur koi doosri website 403 paati hai.

---

## 4) Common commands

```bash
flutter pub get                 # deps
flutter analyze                 # lint (errors dikhayega)
flutter run                     # phone se live run (USB debugging)
flutter build apk --release     # release APK
flutter build apk --release --split-per-abi   # chhoti APKs (arm64-v8a)
```

Phone par install: `adb install -r build/app/outputs/flutter-apk/app-release.apk`
ya APK file ko manually copy karke install karo.

---

## 5) Troubleshooting

* **`Error: No internet permission`** — `android/app/src/main/AndroidManifest.xml`
  ke `<manifest ...>` ke turant baad ye line add karo:
  ```xml
  <uses-permission android:name="android.permission.INTERNET"/>
  ```
  (Flutter ki normal template me ye already hoti hai.)
* **`flutter create` main.dart overwrite kare** — upar wala backup step
  (`cp -r lib ../app_lib_backup` → baad me `mv` back) hamesha follow karo.
* **`sdk` version error** — `flutter --version` chalao; Flutter 3.16+
  chahiye (`>=3.3.0` Dart).
* **APK install par "App not installed"** — purana version uninstall karo
  ya `--split-per-abi` wali APK use karo.
* **App "offline" dikha raha hai** — Menu → Server & connection → sahi live
  URL + **Save & test**. `https://` wahi hona chahiye jo browser me chalta hai.
* **Strict API mode** — app `Origin` header bhejta hai isliye chalta hai;
  phir bhi na chale to URL ka host bilkul same rakho (http/https mix mat karo).

## 6) Notes

* Sirf 2 dependencies: `http` + `shared_preferences` (koi heavy package nahi).
* Default server URL khali hai — pehli baar app khud "No server"
  dikhata hai aur Settings kholti hai.
* Rate limit server ki taraf se hai (120 req/min) — app 429 ko friendly
  message dikhata hai.
* Strict API mode me bhi chalta hai kyunki app `Origin` header bhejta hai.
* `main.py` ko bilkul touch nahi kiya gaya — app sirf public API use karta hai.
