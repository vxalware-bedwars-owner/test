#!/bin/sh
set -e
cd "$(dirname "$0")"
{ printf 'return {'; find src -name '*.luau' ! -name sourceMap.luau | sort | sed 's|^src/||; s|.*|"&",|' | tr -d '\n'; printf '}\n'; } > src/ui/sourceMap.luau
if command -v lune >/dev/null 2>&1; then lune run tools/changelog.luau; fi
darklua process src/init.luau public/novoline.lua
