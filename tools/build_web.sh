#!/usr/bin/env bash
# Export the mobile PWA build to build/web.
# Needs Godot 4.8 on PATH (as `godot`) with the 4.8 web export templates installed.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/web
touch build/.gdignore
# Logo/splash/icon images are stored as base64 text (the push route is
# text-only); materialize them before Godot imports the project.
for f in assets/art/logo.jpg assets/art/logo.png web/splash.png \
         web/icon-144.png web/icon-180.png web/icon-192.png web/icon-512.png icon.png; do
  if [ -f "$f.b64" ]; then base64 -d "$f.b64" > "$f"; fi
done
godot --headless --path . --import >/dev/null 2>&1 || true
godot --headless --path . --export-release "Web" build/web/index.html
# Godot writes the project name into a single-quoted JS string in the service
# worker; the apostrophe in "Can't" breaks it. Use a plain cache prefix.
sed -i.bak "s/^const CACHE_PREFIX = .*/const CACHE_PREFIX = 'ycdc-sw-cache-';/" build/web/index.service.worker.js
rm -f build/web/index.service.worker.js.bak
node --check build/web/index.service.worker.js
echo "Built build/web ($(du -sh build/web | cut -f1))"
