#!/usr/bin/env bash
# Headless render matrix: one DOT emitted, fanned out to GIF + IMAP + CMAPX.
# The same six-factor mêtron drives the target and the test assertion.
source "$(dirname "$0")/../lib/base.sh"

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"

TARGET="${1:-charset}"
VARIANT="${2:-64}"        # boardgame board | charset base offset
N="${3:-4}"
HEAD="${4:-B}"
OUTDIR="${5:-$ROOT/out}"
NAME="${6:-${TARGET}_${VARIANT}_${N}}"
MODE="${7:-heredoc}"      # heredoc | stdin

# 1. Six-factor mêtron: <<'EOF' is a here-doc; pipe with `... | ... -- stdin`.
#    Order in the record is MIN MAX LOW HIGH CURRENT OPTIMAL.
if [[ "$MODE" == stdin ]]; then
  IFS=$' \t\n' read -r MIN MAX LOW HIGH CURRENT OPTIMAL
else
  IFS=$' \t\n' read -r MIN MAX LOW HIGH CURRENT OPTIMAL << 'EOF'
0 4294967295 67968 68000 3 1
EOF
fi

meter_config "$MIN" "$MAX" "$LOW" "$HIGH" "$OPTIMAL" "$CURRENT"
meter_report
export MIN MAX LOW HIGH OPTIMAL CURRENT IFS_METER METER_FROM_ENV=1 GRID_SCALE

case "$TARGET" in
  boardgame)  CMD=(bash "$ROOT/boardgame.sh" "$VARIANT" "$N" -) ;;
  charset)    CMD=(bash "$ROOT/charset.sh" "$N" "$VARIANT" "$HEAD" -) ;;
  storyboard) CMD=(bash "$ROOT/storyboard.sh" "$N" -) ;;
  *) echo "target must be boardgame|charset|storyboard" >&2; exit 1 ;;
esac

# 2. tee fan-out through process substitutions; flag files make completion
#    observable because bash does not wait for process-substitution children.
FLAGS="$(mktemp -d "${TMPDIR:-/tmp}/polyglot-test.XXXXXX")"
trap 'rm -rf "$FLAGS"' EXIT
mkdir -p "$OUTDIR"
rm -f "$FLAGS"/*.done "$OUTDIR/$NAME".{dot,gif,imap,cmapx,html}

"${CMD[@]}" | tee \
  >(neato -n -Tgif   -o "$OUTDIR/$NAME.gif"   2>>"$FLAGS/neato.err" && touch "$FLAGS/gif.done") \
  >(neato -n -Timap  -o "$OUTDIR/$NAME.imap"  2>>"$FLAGS/neato.err" && touch "$FLAGS/imap.done") \
  >(neato -n -Tcmapx -o "$OUTDIR/$NAME.cmapx" 2>>"$FLAGS/neato.err" && touch "$FLAGS/cmapx.done") \
  > "$OUTDIR/$NAME.dot"

for kind in gif imap cmapx; do
  for ((i = 0; i < 200; i++)); do
    [[ -f "$FLAGS/$kind.done" ]] && break
    sleep 0.05
  done
  [[ -f "$FLAGS/$kind.done" ]] || { echo "neato -T$kind did not finish" >&2; exit 1; }
done
for ext in dot gif imap cmapx; do
  [[ -s "$OUTDIR/$NAME.$ext" ]] || { echo "empty output: $NAME.$ext" >&2; exit 1; }
done
if [[ -s "$FLAGS/neato.err" ]]; then
  printf 'graphviz warnings: %s\n' "$(grep -c . "$FLAGS/neato.err")" >&2
fi

# 3. Self-contained HTML harness: GIF + client-side image map.
MAPNAME="$(sed -n 's/.*name="\([^"]*\)".*/\1/p' "$OUTDIR/$NAME.cmapx" | head -1)"
cat > "$OUTDIR/$NAME.html" <<EOF
<!doctype html>
<html lang="en"><head><meta charset="utf-8"><title>$NAME</title></head>
<body>
<h1>$NAME</h1>
<img src="$NAME.gif" usemap="#$MAPNAME" alt="$NAME">
$(cat "$OUTDIR/$NAME.cmapx")
<pre>MIN=$MIN MAX=$MAX LOW=$LOW HIGH=$HIGH CURRENT=$CURRENT OPTIMAL=$OPTIMAL IFS=$IFS_METER</pre>
</body></html>
EOF

# 4. Pixel-geometry assertion from the emitted imap.
python3 "$HERE/check_map.py" "$OUTDIR/$NAME.imap" "$OUTDIR/$NAME.dot"
printf 'serve: cd %s && python3 -m http.server 8080\n' "$OUTDIR" >&2
