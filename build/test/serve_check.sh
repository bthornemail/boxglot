#!/usr/bin/env bash
# Start python3 -m http.server, fetch the generated map page over HTTP, and
# assert the GIF + IMAP/CMAPX wiring without a browser.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
OUT="${1:-$ROOT/out}"
NAME="${2:-matrix_charset}"
PORT="${3:-8080}"

[[ -f "$OUT/$NAME.html" ]] || { echo "missing $OUT/$NAME.html" >&2; exit 1; }

cd "$OUT"
python3 -m http.server "$PORT" --bind 127.0.0.1 >/dev/null 2>&1 &
SERVER_PID=$!
trap 'kill "$SERVER_PID" 2>/dev/null || true' EXIT

for ((i = 0; i < 100; i++)); do
  if curl -fsS "http://127.0.0.1:$PORT/$NAME.html" -o /tmp/opencode/serve.html 2>/dev/null; then
    break
  fi
  sleep 0.05
done

curl -fsS "http://127.0.0.1:$PORT/$NAME.gif"  -o /tmp/opencode/serve.gif
curl -fsS "http://127.0.0.1:$PORT/$NAME.imap" -o /tmp/opencode/serve.imap
curl -fsS "http://127.0.0.1:$PORT/$NAME.cmapx" -o /tmp/opencode/serve.cmapx
curl -fsS "http://127.0.0.1:$PORT/$NAME.plain" -o /tmp/opencode/serve.plain
curl -fsS "http://127.0.0.1:$PORT/sliderule.html" -o /tmp/opencode/serve_spa.html
curl -fsS "http://127.0.0.1:$PORT/unicode_vm.bin" -o /tmp/opencode/serve_vm.bin

grep -q '<img src="'"$NAME"'.gif" usemap="#' /tmp/opencode/serve.html
grep -q 'state.svg' /tmp/opencode/serve_spa.html
grep -q 'plainFile' /tmp/opencode/serve_spa.html
grep -q 'vmFile' /tmp/opencode/serve_spa.html
grep -q '<map id=' /tmp/opencode/serve.html
AREAS=$(grep -c '<area' /tmp/opencode/serve.html)
RECTS=$(grep -c '^rect ' /tmp/opencode/serve.imap)
[[ "$AREAS" -eq "$RECTS" ]]
[[ -s /tmp/opencode/serve.gif ]]
[[ "$(wc -c </tmp/opencode/serve_vm.bin)" -eq 8192 ]]

printf 'PASS: served %s (%s areas, %s imap rects)\n' "$NAME" "$AREAS" "$RECTS"
