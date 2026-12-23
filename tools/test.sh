#!/usr/bin/env bash
# Importa el proyecto y ejecuta las suites en paralelo (JOBS, 8 por defecto). Uso: tools/test.sh [suite...]
# GODOT debe apuntar al ejecutable de consola de Godot 4.7.1.
set -u
cd "$(dirname "$0")/.."
export GODOT="${GODOT:-$(cd ../ && pwd)/Godot_v4.7.1-stable_win64.exe/Godot_v4.7.1-stable_win64_console.exe}"
[ -x "$GODOT" ] || { echo "No encuentro Godot; define GODOT" >&2; exit 2; }
if [ -z "${SKIP_IMPORT:-}" ]; then
	import_log="$(timeout 100 "$GODOT" --headless --path . --import 2>&1)"
	code=$?
	if [ $code -ne 0 ] || grep -qE "SCRIPT ERROR|Parse Error|^ERROR" <<<"$import_log"; then
		echo "$import_log"; echo "IMPORT FAILED"; exit 1
	fi
fi
if [ $# -eq 0 ]; then
	set -- $(ls tests/test_*.gd | sed -E 's#.*/test_(.*)\.gd#\1#' | grep -vx case)
fi
printf '%s\n' "$@" | xargs -P "${JOBS:-8}" -I{} bash -c '
	out="$(timeout 60 "$GODOT" --headless --path . res://tests/run_tests.tscn -- --only={} 2>&1)"; code=$?
	printf "== %s (exit %s)\n%s\n" "{}" "$code" "$out"; exit $code'
