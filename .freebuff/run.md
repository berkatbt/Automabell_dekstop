# automaBELL Desktop — Web Preview Run Doc

The Flutter desktop app is previewed in a browser via a **release web build** served by a tiny
Dart static server (no python/node needed — only the Flutter SDK, which ships `dart`).

## 1. Reproduce the artifacts

From the project root:

```bash
flutter pub get

# Web build -> build/web/
# Notes:
#  - lib/main.dart guards FFI init with `if (!kIsWeb)` so the app boots on web
#    (providers gracefully fall back to empty data; audio/path_provider are desktop-only).
#  - web/index.html sets `window.flutterConfiguration = { forceWebGL: false }` so
#    CanvasKit can fall back to software rendering in GPU-less webviews.
flutter build web

# Static server (dart:io only, no deps)
dart compile exe .freebuff/serve_web.dart -o .freebuff/serve_web.exe
```

## 2. Run the server

```bash
# Serves ./build/web at http://127.0.0.1:8080 (change the port as needed)
nohup ./.freebuff/serve_web.exe 8080 > .freebuff/preview-<id>.log 2>&1 &

# Verify it answers
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:8080/   # -> 200

# Windows PID for register_preview (WINPID column):
tasklist | grep serve_web

# Stop:
taskkill //F //IM serve_web.exe
```

Port: 8080 (default). Check it is free with `netstat -ano | grep :8080` first.

Caveat: the app's live canvas sits inside the Flutter glass-pane shadow DOM, so the thread's
screenshot/snapshot APIs may report "no frames" — the user's Preview tab still renders it.
Verification alternative: `canvas.toDataURL()` from `preview_evaluate` returns a >100 KB PNG
when the UI is painted.
