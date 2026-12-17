#!/data/data/com.termux/files/usr/bin/env bash
set -euo pipefail

# Positional parameters $1..$7 map to pip values 0..6
set -- Zeros Ones Twos Threes Fours Fives Sixes

emit_orientation() {
  local orientation="$1"      # Horizontal or Vertical
  local upper_orient="${orientation^^}"
  local base_cp="$2"          # 0x1F030 for Horizontal, 0x1F062 for Vertical
  shift 2                     # Remove orientation & base_cp so "$@" is Zeros..Sixes

  local hex glyph
  printf -v hex '%X' "$base_cp"
  printf -v glyph "\\U$(printf '%08x' "$base_cp")"

  cat <<EOF
    subgraph cluster_${orientation}Tiles {
        "U+${hex}" -- "${glyph}" -- "DOMINO TILE ${upper_orient} BACK"
EOF

  local row_idx=0
  for row_name in "$@"; do
    cat <<EOF

        subgraph cluster_${orientation}Tile${row_name} {
EOF
    for ((col = 0; col <= 6; col++)); do
      local cp=$((base_cp + 1 + (row_idx * 7) + col))
      printf -v hex '%X' "$cp"
      printf -v glyph "\\U$(printf '%08x' "$cp")"
      printf '            "U+%s" -- "%s" -- "DOMINO TILE %s-%02d-%02d"\n' \
        "$hex" "$glyph" "$upper_orient" "$row_idx" "$col"
    done
    printf '        }\n'
    ((++row_idx))
  done

  printf '    }\n'
}

cat <<'EOF'
graph DominoTiles {
    charset="UTF-8"
    "U+1F030" -- "Domino Tiles" -- "U+1F093"

EOF

emit_orientation "Horizontal" 0x1F030 "$@"
echo
emit_orientation "Vertical" 0x1F062 "$@"

echo "}"
