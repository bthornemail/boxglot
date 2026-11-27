#!/usr/bin/env bash
# CharacterSetPolyglot target:
#   NRCS, CP437, ISO 646, DMCS/MCS, DEC Hebrew 8-bit, CP862, SI 960,
#   ASCII(Unicode C0), Extended ASCII(Unicode C1), Unicode
# Uses ONLY the shared algorithms in lib/base.sh.
source "$(dirname "$0")/lib/base.sh"

N="${1:-4}"
BASE="${2:-0}"
HEAD="${3:-B}"           # head face: B = your cross-section, U = first storyboard
OUT="${4:-charset.dot}"

N="$(cube_guard "$N")"
BASE="$(constrain "$BASE" 0 255)"
[[ "$HEAD" == U || "$HEAD" == B ]] || { echo "head must be U or B" >&2; exit 1; }
meter_apply 0 127 $((0x10980)) $((0x109A0)) 1 "$N"
iso_preset "$N"
DEC_TERMS_ALL=(B K 0 '%5' '"4' '>')
DEC_ORDER="$(dec_degree "${DEC_TERMS_ALL[@]}")"   # highest inheritance order = 5

# 20-field charset records -> arrays, cross-checked against the shared algebra.
declare -A R_HEX R_ZONE R_A0 R_A1 R_A2 R_A3 R_A4 R_A5 R_A6 R_A7
declare -A R_U5 R_U5L R_U1 R_U1L R_U4 R_U4L R_U7 R_U7L R_KNOT R_DELTA R_IFS
while IFS=$'\037' read -r b hex zone a0 a1 a2 a3 a4 a5 a6 a7 u5 u5l u1 u1l u4 u4l u7 u7l knot delta ifs; do
  R_HEX[$b]="$hex"; R_ZONE[$b]="$zone"
  R_A0[$b]="$a0"; R_A1[$b]="$a1"; R_A2[$b]="$a2"; R_A3[$b]="$a3"
  R_A4[$b]="$a4"; R_A5[$b]="$a5"; R_A6[$b]="$a6"; R_A7[$b]="$a7"
  R_U5[$b]="$u5"; R_U5L[$b]="$u5l"; R_U1[$b]="$u1"; R_U1L[$b]="$u1l"
  R_U4[$b]="$u4"; R_U4L[$b]="$u4l"; R_U7[$b]="$u7"; R_U7L[$b]="$u7l"
  R_KNOT[$b]="$knot"; R_DELTA[$b]="$delta"; R_IFS[$b]="$ifs"
  zone_of "$b"; [[ "$ZONE" == "$zone" ]] || { echo "zone mismatch 0x$hex" >&2; exit 1; }
  utf8_len "$((16#$u5))"; [[ "$ULEN" == "$u5l" ]] || { echo "utf8 mismatch 0x$hex" >&2; exit 1; }
done <<< "$(charset_rows "$BASE" "$(( N * N ))")"

charset_payload() {      # callback for emit_cube_grid
  local face="$1" b="$2" tag=""
  case "$face" in
    "$HEAD")
      if [[ "${R_KNOT[$b]}" == 1 ]]; then tag="⌘"; fi
      if [[ "${R_DELTA[$b]}" == 1 ]]; then tag="◆"; fi
      PAYLOAD="\\nHEAD:${R_A1[$b]}|U+${R_U1[$b]}(${R_U1L[$b]}B)${tag}"
      ;;
    U|B)
      PAYLOAD="\\n0x${R_HEX[$b]}[${R_ZONE[$b]}]"
      ;;
    L) PAYLOAD="\\n960:${R_A3[$b]}|H8:${R_A4[$b]}(U+${R_U4[$b]},${R_U4L[$b]}B)" ;;
    F)
      if [[ "${R_IFS[$b]}" != "-" ]]; then tag=" [\$IFS:${R_IFS[$b]}]"; fi
      PAYLOAD="\\n437:${R_A5[$b]}(U+${R_U5[$b]},${R_U5L[$b]}B)${tag}"
      ;;
    R)
      if [[ "${R_KNOT[$b]}" == 1 ]]; then tag="⌘"; fi
      PAYLOAD="\\n646:${R_A0[$b]}/${R_A1[$b]}|MCS:${R_A2[$b]}${tag}"
      if [[ "${R_DELTA[$b]}" == 1 ]]; then FILL2="#FF758F"; fi
      ;;
    D) PAYLOAD="\\n869:${R_A6[$b]}|862:${R_A7[$b]}(${R_U7L[$b]}B)" ;;
  esac
}

emit_charset() {
  dot_open CharacterSetPolyglot
  dot_legend "CHARACTERSETPOLYGOT | base=0x$(printf '%02X' "$BASE") | head=${HEAD}\\nNRCS/CP437/646/DMCS/DEC-Hebrew8(exact)/CP862/SI960/C0/C1/Unicode | DEC_ORDER=${DEC_ORDER}/5 (B,K,0,%5,\\\"4,>)\\nA:${BITS_A}b/${PAGES_A}p B:${BITS_B}b/${PAGES_B}p C:${BITS_C}b/${PAGES_C}p | METER_VAL=${METER_VAL} | INDEX_f=(COL_i<<4)|ROW_i | UTF8:1/2/3/4B"
  dot_compass
  dot_frame
  emit_cube_grid "$N" "$BASE" charset_payload
  emit_seams "$N"
  dot_close
}

if [[ "$OUT" == "-" ]]; then
  emit_charset
else
  mkdir -p "$(dirname "$OUT")"
  emit_charset > "$OUT"
  printf 'wrote %s\n' "$OUT" >&2
fi
