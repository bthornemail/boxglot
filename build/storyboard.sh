#!/usr/bin/env bash
# StoryBoard target:
#   Egyptian Hieroglyph Format Controls U+13430..U+1345F (48)
#   Anatolian Hieroglyphs            U+14400..U+1467F (640)
#   Gardiner's Sign List             U+13000..U+1342F (1072)
#   Egyptian Hieroglyphs Extended-A  U+13460..U+143FF (4000)
# Uses ONLY the shared algorithms in lib/base.sh.
source "$(dirname "$0")/lib/base.sh"

N="${1:-4}"
OUT="${2:-storyboard.dot}"
N="$(cube_guard "$N")"

# Six-factor meter bounds the 0x00..0xFFFFFFFF code-point space.
meter_apply 0 "$CODE_MAX" $((0x13430)) $((0x14400)) 1 "$N"
iso_preset "$N"

# Face:base:count:title -- each record is split by a here-string.
BLOCKS=(
  "U:$((0x13430)):48:Format Controls"
  "L:$((0x13000)):1072:Gardiner Sign List"
  "F:$((0x13460)):4000:Hieroglyphs Extended-A"
  "R:$((0x14400)):640:Anatolian Hieroglyphs"
)
declare -A BLOCK_BASE GLYPH NAME
for spec in "${BLOCKS[@]}"; do
  IFS=: read -r face lo cnt title <<< "$spec"
  BLOCK_BASE[$face]="$lo"
  k=0
  while IFS=$'\037' read -r cp h4 h8 g ulen nm raw; do
    if (( k < N * N )); then
      GLYPH[$face:$k]="$g"; NAME[$face:$k]="$nm"
    fi
    ((++k))
  done <<< "$(unicode_rows "$lo" "$((lo + cnt - 1))")"
done

story_payload() {        # callback for emit_cube_grid (BASE is 0)
  local face="$1" cp="$2" b="$3" k=$(( $2 & 0xFF )) g
  case "$face" in
    U|L|F|R)
      g="${GLYPH[$face:$k]:-·}"
      local basev="${BLOCK_BASE[$face]}"
      hex4 "$(( basev + k ))"
      PAYLOAD="\\nU+$HEX4:$g"
      ;;
    B) PAYLOAD="\\nIFS=${IFS_METER}|CUR=${CURRENT}" ;;
    D) hex2 "$k"; PAYLOAD="\\nidx:$HEX2" ;;
  esac
}

SPECS=(
  "Fc:U:1:0:#F4F6F9:black"
  "Gl:L:0:1:#FFE4CC:black"
  "Ex:F:1:1:#D8F3DC:black"
  "An:R:2:1:#FAD2E1:black"
  "Mt:B:3:1:#D0E1F9:black"
  "Ix:D:1:2:#FFF3B0:black"
)

emit_storyboard() {
  dot_open StoryBoard
  dot_legend "STORYBOARD | N=${N} | blocks: FmtCtl 13430..1345F (48), Gardiner 13000..1342F (1072), Ext-A 13460..143FF (4000), Anatolian 14400..1467F (640)\\nBoundary: 0x00000000..0xFFFFFFFF | MIN=${MIN} MAX=${MAX} LOW=$(printf '0x%X' "$LOW") HIGH=$(printf '0x%X' "$HIGH") OPT=${OPTIMAL} CUR=${CURRENT} IFS=${IFS_METER}\\nISO C_${ISO_I}(${CW}x${CH}) > B_${ISO_I}(${BW}x${BH}) > A_${ISO_I}(${AW}x${AH})"
  dot_compass
  dot_frame
  emit_cube_grid "$N" 0 story_payload "${SPECS[@]}"
  emit_seams "$N"
  dot_close
}

if [[ "$OUT" == "-" ]]; then
  emit_storyboard
else
  mkdir -p "$(dirname "$OUT")"
  emit_storyboard > "$OUT"
  printf 'wrote %s\n' "$OUT" >&2
fi
