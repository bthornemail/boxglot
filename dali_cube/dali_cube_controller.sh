#!/usr/bin/env bash
set -euo pipefail

N="${1:-3}" # Cube size (2..15), defaults to 3x3x3
if (( N < 1 || N > 64 )); then
  echo "Usage: $0 <1..64>" >&2
  exit 1
fi

# Positional parameters: "Face:ColBlock:RowBlock:HexColor"
set -- \
  "U:1:0:#FFFFFF" \
  "L:0:1:#FF5800" \
  "F:1:1:#009B48" \
  "R:2:1:#B71234" \
  "B:3:1:#0046AD" \
  "D:1:2:#FFD500"

cat <<'EOF'
graph DaliCube {
    layout=neato
    bgcolor="transparent"
    URL="/"
    graph [class="dali_graph"]
    node [shape=box, style=filled, width=0.6, height=0.6, fixedsize=shape, fontsize=8]
EOF

for spec in "$@"; do
  IFS=':' read -r face bx by color <<< "$spec"
  printf '\n    // Face %s (%dx%d)\n' "$face" "$N" "$N"

  for ((r = 0; r < N; r++)); do
    for ((c = 0; c < N; c++)); do
      x=$((bx * N + c))
      y=$((-1 * (by * N + r)))
      printf '    "%s_%d_%d" [label="%s%d,%d", URL="%s", fillcolor="%s", pos="%d,%d!"]\n' \
        "$face" "$r" "$c" "$face" "$r" "$c" "/x$x/y$y" "$color" "$x" "$y"

      # Internal horizontal & vertical grid edges
      (( c + 1 < N )) && printf '    "%s_%d_%d" -- "%s_%d_%d"\n' "$face" "$r" "$c" "$face" "$r" "$((c + 1))"
      (( r + 1 < N )) && printf '    "%s_%d_%d" -- "%s_%d_%d"\n' "$face" "$r" "$c" "$face" "$((r + 1))" "$c"
    done
  done
done

echo "}"
