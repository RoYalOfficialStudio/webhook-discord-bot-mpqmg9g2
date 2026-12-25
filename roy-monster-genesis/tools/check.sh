#!/usr/bin/env bash
# Baut den Place und führt alle Prüfungen aus. Erwartet rojo, lune, luau-ast und luau-lsp in $TOOLS.
set -e
cd "$(dirname "$0")/.."
T="${TOOLS:-$HOME/.roy-tools}"
mkdir -p dist
"$T/rojo" build -o dist/RoY_MG_M6.rbxlx
"$T/rojo" sourcemap -o /tmp/roy-sourcemap.json --include-non-scripts >/dev/null
"$T/luau-lsp" analyze --sourcemap /tmp/roy-sourcemap.json --definitions "$T/globalTypes.d.luau" src 2>&1 | grep -v '^\[' && exit 1
"$T/lune" run tests/run.luau
