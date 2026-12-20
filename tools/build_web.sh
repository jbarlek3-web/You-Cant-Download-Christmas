#!/usr/bin/env bash
# Export the mobile PWA build to build/web.
# Needs Godot 4.8 on PATH (as `godot`) with the 4.8 web export templates installed.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/web
touch build/.gdignore
godot --headless --path . --import >/dev/null 2>&1 || true
godot --headless --path . --export-release "Web" build/web/index.html
# Godot writes the project name into a single-quoted JS string in the service
# worker; the apostrophe in "Can't" breaks it. Use a plain cache prefix.
sed -i.bak "s/^const CACHE_PREFIX = .*/const CACHE_PREFIX = 'ycdc-sw-cache-';/" build/web/index.service.worker.js
rm -f build/web/index.service.worker.js.bak
node --check build/web/index.service.worker.js
echo "Built build/web ($(du -sh build/web | cut -f1))"
