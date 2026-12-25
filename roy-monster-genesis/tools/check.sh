#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
T="${TOOLS:-$HOME/.roy-tools}"
mkdir -p dist
"$T/rojo" build -o dist/RoY_MG_M7.rbxlx
"$T/lune" run tests/run.luau
if [ "${DEPTHS:-0}" = "1" ]; then "$T/lune" run tests/depths.luau; fi
if [ -n "${NODE_MODULES:-}" ]; then
 TOOLS="$T" node preview/build.mjs
 node preview/parity.mjs
fi
