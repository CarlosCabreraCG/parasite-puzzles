#!/usr/bin/env bash
# Prueba online con dos procesos reales de Godot, solo por 127.0.0.1. Uso: tools/test_online.sh
# GODOT debe apuntar al ejecutable de consola de Godot 4.7.1. El proyecto debe estar importado.
set -u
cd "$(dirname "$0")/.."
GODOT="${GODOT:-$(cd ../ && pwd)/Godot_v4.7.1-stable_win64.exe/Godot_v4.7.1-stable_win64_console.exe}"
[ -x "$GODOT" ] || { echo "No encuentro Godot; define GODOT" >&2; exit 2; }
port=$((30000 + RANDOM % 20000))
logs="$(mktemp -d)"
pids=()

# Solo termina los procesos lanzados aquí. En Windows el ejecutable de consola abre un hijo: hace falta /T.
stop() {
	kill -0 "$1" 2>/dev/null || return 0
	if [ -r "/proc/$1/winpid" ]; then
		MSYS_NO_PATHCONV=1 taskkill /PID "$(cat "/proc/$1/winpid")" /T /F >/dev/null 2>&1
	else
		kill "$1" 2>/dev/null
	fi
}
cleanup() {
	for pid in "${pids[@]}"; do stop "$pid"; done
	rm -rf "$logs"
}
trap cleanup EXIT

launch() {
	"$GODOT" --headless --path . res://multiplayer/tests/online_e2e.tscn -- --role="$1" --port="$port" \
		>"$logs/$1.log" 2>&1 &
	pids+=($!)
}

launch host
for _ in $(seq 100); do
	grep -q HOST_READY "$logs/host.log" && break
	sleep 0.1
done
launch client

deadline=$((SECONDS + 57))
while [ $SECONDS -lt $deadline ]; do
	kill -0 "${pids[0]}" 2>/dev/null || kill -0 "${pids[1]}" 2>/dev/null || break
	sleep 0.3
done

result=0
for role in host client; do
	echo "== $role"
	cat "$logs/$role.log"
	grep -q "^E2E $role failed=0" "$logs/$role.log" || result=1
	grep -qE "SCRIPT ERROR|^ERROR|Parse Error" "$logs/$role.log" && result=1
done
[ $result -eq 0 ] && echo "ONLINE OK" || echo "ONLINE FAILED"
exit $result
