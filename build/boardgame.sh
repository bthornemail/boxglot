#!/usr/bin/env bash
# BoardGame target: Dominoes | Rubik Cube | Playing Cards
# Uses ONLY the shared algorithms in lib/base.sh.
source "$(dirname "$0")/lib/base.sh"

BOARD="${1:-dominoes}"   # dominoes | cards | cube
N="${2:-3}"              # cube extent, constrained to 2..15
OUT="${3:-boardgame.dot}"

case "$BOARD" in
  dominoes) LO=$((0x1F030)); HI=$((0x1F093)); TITLE="Dominoes U+1F030..U+1F093" ;;
  cards)    LO=$((0x1F0A0)); HI=$((0x1F0FF)); TITLE="Playing Cards U+1F0A0..U+1F0FF" ;;
  cube)     LO=0;           HI=0;            TITLE="Bare Dali/Rubik Cube" ;;
  *) echo "usage: $0 [dominoes|cards|cube] [N:2..15] [out.dot]" >&2; exit 1 ;;
esac

N="$(cube_guard "$N")"
meter_apply 0 127 $((0x10980)) $((0x109A0)) 1 "$N"   # injected mêtron wins if present
iso_preset "$N"

# Unicode block rows -> associative glyph table via a here-string bridge.
declare -A GLYPH
if [[ "$BOARD" != cube ]]; then
  while IFS=$'\037' read -r cp h4 h8 g ulen name raw; do
    GLYPH[$cp]="$g"
  done <<< "$(unicode_rows "$LO" "$HI")"
fi

board_payload() {        # callback for emit_cube_grid
  local face="$1" cp="$2" b="$3" hx
  if [[ "$BOARD" == cube ]]; then
    hex2 "$b"; PAYLOAD="\\n#$b(0x$HEX2)"
  else
    printf -v hx '%X' "$cp"
    PAYLOAD="\\nU+$hx:${GLYPH[$cp]:-·}"
  fi
}

emit_boardgame() {
  dot_open BoardGame
  dot_legend "BOARDGAME | ${TITLE}\\nN=${N} (${N}x${N}x${N}) | MIN=0b0 MAX=0x7F LOW=U+10980 HIGH=U+109A0 OPT=0o1 CUR=${N} IFS=${METER_VAL}\\nISO C_${ISO_I}(${CW}x${CH}) > B_${ISO_I}(${BW}x${BH}) > A_${ISO_I}(${AW}x${AH})"
  dot_compass
  dot_frame
  emit_cube_grid "$N" "$LO" board_payload
  emit_seams "$N"
  dot_close
}

if [[ "$OUT" == "-" ]]; then
  emit_boardgame
else
  mkdir -p "$(dirname "$OUT")"
  emit_boardgame > "$OUT"
  printf 'wrote %s\n' "$OUT" >&2
fi
