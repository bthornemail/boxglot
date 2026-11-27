#!/usr/bin/env bash
# Build all three targets from the shared base algorithms.
source "$(dirname "$0")/lib/base.sh"

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="${1:-$HERE/out}"
mkdir -p "$OUT"

bash "$HERE/boardgame.sh"   dominoes 3 "$OUT/boardgame_dominoes.dot"
bash "$HERE/boardgame.sh"   cards    3 "$OUT/boardgame_cards.dot"
bash "$HERE/boardgame.sh"   cube     3 "$OUT/boardgame_cube.dot"
bash "$HERE/charset.sh"     4 0   B   "$OUT/charset_c0.dot"
bash "$HERE/charset.sh"     4 96  U   "$OUT/charset_0x60.dot"
bash "$HERE/storyboard.sh"  4          "$OUT/storyboard.dot"

if command -v neato >/dev/null 2>&1; then
  for f in "$OUT"/*.dot; do
    neato -n -Tsvg "$f" -o "${f%.dot}.svg" 2>/dev/null || true
  done
fi

# 8,192-byte (65,536-bit) ELF64 + Unicode VM image for the SPA loader.
bash "$HERE/vm/build_vm.sh" "$OUT/unicode_vm.bin" >&2
printf 'build complete: %s\n' "$OUT" >&2
