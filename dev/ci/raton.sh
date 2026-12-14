#!/usr/bin/env bash
# Mouse tests of the Centre's colour editor, the welcome steps and the widget inspector: real QML components driven by
# QtTest's simulated mouse in an offscreen quickshell, with throwaway config/state folders (your desktop is not touched).
set -u
cd "$(dirname "$0")/../.."
t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
salida="$(HOME="$t" XDG_CONFIG_HOME="$t/c" XDG_STATE_HOME="$t/s" XDG_CACHE_HOME="$t/k" XDG_DATA_HOME="$t/d" QT_QPA_PLATFORM="${QT_QPA_PLATFORM_RATON:-offscreen}" \
          timeout 60 qs -p dev/ci/raton 2>&1 | grep -oE "(OK|FALLO) .*|TypeError.*|ReferenceError.*|Error: .*")"
echo "$salida"
[ -n "$salida" ] && ! grep -q "^FALLO" <<< "$salida" && [ "$(grep -c "^OK" <<< "$salida")" -ge 25 ]
