#!/usr/bin/env bash
# Baut den Place und führt alle Prüfungen nebeneinander aus. Erwartet rojo, lune, luau-ast und luau-lsp in $TOOLS.
# DEPTHS=1 ergänzt alle 2.000 Kombinationen aus Ei und Tiefe und zwei komplette Spielfortschritte (rund eine Minute).
# NODE_MODULES=... baut zusätzlich die Vorschau und vergleicht sie mit dem Luau-Code.
set -eu
cd "$(dirname "$0")/.."
T="${TOOLS:-$HOME/.roy-tools}"
L="$(mktemp -d)"
trap 'rm -rf "$L"' EXIT
mkdir -p dist
"$T/rojo" build -o dist/RoY_MG_M7_1.rbxlx
"$T/rojo" sourcemap -o "$L/sourcemap.json" --include-non-scripts >/dev/null
names=() pids=()
job() { names+=("$1"); shift; "$@" >"$L/${#names[@]}" 2>&1 & pids+=($!); }
job "Statische Prüfung" "$T/luau-lsp" analyze --sourcemap "$L/sourcemap.json" --definitions "$T/globalTypes.d.luau" src
job "Regeln und Laufzeit" "$T/lune" run tests/run.luau
if [ "${DEPTHS:-0}" = "1" ]; then
  job "Tiefen 1-50" "$T/lune" run tests/depths.luau 1 50
  job "Tiefen 51-100" "$T/lune" run tests/depths.luau 51 100
  job "Fortschritt Flügel" "$T/lune" run tests/progress.luau wings
  job "Fortschritt Panzer" "$T/lune" run tests/progress.luau armor
fi
bad=0
for i in "${!pids[@]}"; do
  r=OK; wait "${pids[$i]}" || { r=FEHLER; bad=1; }
  echo "== ${names[$i]}: $r"; tail -n 60 "$L/$((i + 1))" | grep -v '^\[INFO\]\|^\[WARN\]' || true
done
[ "$bad" = 0 ]
if [ -n "${NODE_MODULES:-}" ]; then
  TOOLS="$T" node preview/build.mjs
  node preview/parity.mjs
fi
