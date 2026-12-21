#!/data/data/com.termux/files/usr/bin/env bash
set -euo pipefail
N="${1:-3}"
MOVE="${2:-2Fw}"

echo "DEBUG: reached line 7"
if [[ ! "$N" =~ ^[0-9]+$ ]] || (( N < 2 || N > 15 )); then
    echo "Usage: $0 <2..15> [move_notation]" >&2
    exit 1
fi

i1=1; i2=2; i3=3; i4=4
move_re="^([1-9][0-9]*)?([FURBLDfurbl])(w)?(2)?$"

if [[ "$MOVE" =~ $move_re ]]; then
    DEPTH_C="${BASH_REMATCH[1]:-1}"
    FACE_CORE="${BASH_REMATCH[2]}"

    if [[ -n "${BASH_REMATCH[3]:-}" || "$FACE_CORE" =~ [a-z] ]]; then
        WIDE_B="w"
    else
        WIDE_B="-"
    fi

    case "${BASH_REMATCH[4]:-}" in
        "'") DIR_A="CCW" ;;
        "2") DIR_A="180" ;;
        *)   DIR_A="CW" ;;
    esac
else
    printf 'Error: Invalid move notation: %s\n' "$MOVE" >&2
    printf "Expected: [depth]FURBL[w][2 or ']\\n" >&2
    exit 1
fi

if [ "$N" -le 3 ]; then
  set -- "4" "12.8" "9.0" "13.9" "9.8" "11.7" "8.3" "-6.40" "4.50" "-5.55" "3.65" "5.55" "6.40" "-4.50" "-3.65"
elif [ "$N" -le 6 ]; then
  set -- "3" "18.0" "12.8" "19.7" "13.9" "16.5" "11.7" "-9.00" "6.40" "-8.15" "5.55" "8.15" "9.00" "-6.40" "-5.55"
elif [ "$N" -le 9 ]; then
  set -- "2" "25.5" "18.0" "27.8" "19.7" "23.4" "16.5" "-12.75" "9.00" "-11.90" "8.15" "11.90" "12.75" "-9.00" "-8.15"
elif [ "$N" -le 12 ]; then
  set -- "1" "36.1" "25.5" "39.4" "27.8" "33.1" "23.4" "-18.05" "12.75" "-17.20" "11.90" "17.20" "18.05" "-12.75" "-11.90"
else
  set -- "0" "51.1" "36.1" "55.7" "39.4" "46.8" "33.1" "-25.55" "18.05" "-24.70" "17.20" "24.70" "25.55" "-18.05" "-17.20"
fi

ISO_I="$1"; CW="$2"; CH="$3"; BW="$4"; BH="$5"; AW="$6"; AH="$7"
NEG_HX="$8"; POS_HY="$9"; IN_NEG_X="${10}"; IN_POS_Y="${11}"; IN_POS_X="${12}"; POS_HX="${13}"; NEG_HY="${14}"; IN_NEG_Y="${15}"

emit_border_compass() {
  local id="$1" x1="$2" y1="$3" p1="$4" x2="$5" y2="$6" p2="$7" title="$8"
  printf '    "%s_1" [shape=circle, width=0.55, label="%s\\nCW", fillcolor="#F4F4F4", pos="%s,%s!"]\n' "$id" "$title" "$x1" "$y1"
  printf '    "%s_2" [shape=circle, width=0.55, label="%s\\nCCW", fillcolor="#DCDCDC", pos="%s,%s!"]\n' "$id" "$title" "$x2" "$y2"
  printf '    "%s_1":%s -- "%s_2":%s [penwidth=2.2, color="#222222", label="A:%s"]\n' "$id" "$p1" "$id" "$p2" "$DIR_A"
}

cat << DOTHEAD
graph DaliISOCube {
    layout=neato
    dpi=72
    size="${CW},${CH}!"
    page="${CW},${CH}"
    splines=false
    node [shape=box, style=filled, width=1.0, height=1.0, fixedsize=shape, fontsize=9]
    "ISO_Legend" [shape=note, width=3.8, height=1.1, fillcolor="#FFFBE6", pos="0,${POS_HY}!", label="Move: ${MOVE} | Face: ${FACE_CORE}\\nC_${ISO_I} Depth: ${DEPTH_C} | B_${ISO_I} Wide: ${WIDE_B} | A_${ISO_I} Dir: ${DIR_A}"]
DOTHEAD

emit_border_compass "NW" "$NEG_HX" "$POS_HY" "se" "$IN_NEG_X" "$IN_POS_Y" "nw" "NW"
emit_border_compass "NE" "$IN_POS_X" "$IN_POS_Y" "ne" "$POS_HX" "$POS_HY" "sw" "NE"
emit_border_compass "SW" "$NEG_HX" "$NEG_HY" "ne" "$IN_NEG_X" "$IN_NEG_Y" "sw" "SW"
emit_border_compass "SE" "$IN_POS_X" "$IN_NEG_Y" "se" "$POS_HX" "$NEG_HY" "nw" "SE"

cat << 'DOTFRAME'
    "NW_1":e -- "NE_2":w [style=dashed, color="#888888", label="C_i North"]
    "NE_2":s -- "SE_2":n [style=dashed, color="#888888", label="C_i East"]
    "SE_2":w -- "SW_1":e [style=dashed, color="#888888", label="C_i South"]
    "SW_1":n -- "NW_1":s [style=dashed, color="#888888", label="C_i West"]
DOTFRAME

if [ "$N" -eq 2 ]; then
  cat << 'DOT2X2'
    "B_0_0" [label="Bb 0,0", fillcolor="#0046AD", fontcolor="white", pos="-0.5,0.5!"]
    "B_0_1" [label="Bb 0,1", fillcolor="#0046AD", fontcolor="white", pos="0.5,0.5!"]
    "B_1_0" [label="Bb 1,0", fillcolor="#0046AD", fontcolor="white", pos="-0.5,-0.5!"]
    "B_1_1" [label="Bb 1,1", fillcolor="#0046AD", fontcolor="white", pos="0.5,-0.5!"]
    "B_0_0":e -- "B_0_1":w
    "B_1_0":e -- "B_1_1":w
    "B_0_0":s -- "B_1_0":n
    "B_0_1":s -- "B_1_1":n
    "Bb_Center" [shape=diamond, width=0.85, height=0.85, label="Bb\nCenter (:c)", fillcolor="#FFD500", pos="0,0!"]
    "Bb_Center":nw -- "B_0_0":c
    "Bb_Center":ne -- "B_0_1":c
    "Bb_Center":sw -- "B_1_0":c
    "Bb_Center":se -- "B_1_1":c
    "Dir_North" [shape=plaintext, label="North (n)", pos="0,1.4!"]
    "Dir_East"  [shape=plaintext, label="East (e)",  pos="1.6,0!"]
    "Dir_South" [shape=plaintext, label="South (s)", pos="0,-1.4!"]
    "Dir_West"  [shape=plaintext, label="West (w)",  pos="-1.6,0!"]
    "B_0_0":n -- "Dir_North":sw
    "B_0_1":n -- "Dir_North":se
    "B_0_1":e -- "Dir_East":nw
    "B_1_1":e -- "Dir_East":sw
    "B_1_0":s -- "Dir_South":nw
    "B_1_1":s -- "Dir_South":ne
    "B_0_0":w -- "Dir_West":ne
    "B_1_0":w -- "Dir_West":se
    "Face_Uu" [label="Uu", fillcolor="#FFFFFF", pos="0,2.5!"]
    "Face_Rr" [label="Rr", fillcolor="#B71234", fontcolor="white", pos="2.8,0!"]
    "Face_Dd" [label="Dd", fillcolor="#FFD500", pos="0,-2.5!"]
    "Face_Ll" [label="Ll", fillcolor="#FF5800", pos="-2.8,0!"]
    "Face_Ff" [label="Ff", fillcolor="#009B48", fontcolor="white", pos="2.3,2.3!"]
    "Bb_Center":c -- "Dir_North":_ [style=dashed]
    "Dir_North":_ -- "Face_Uu":s [style=dashed]
    "Bb_Center":c -- "Dir_East":_  [style=dashed]
    "Dir_East":_  -- "Face_Rr":w [style=dashed]
    "Bb_Center":c -- "Dir_South":_ [style=dashed]
    "Dir_South":_ -- "Face_Dd":n [style=dashed]
    "Bb_Center":c -- "Dir_West":_  [style=dashed]
    "Dir_West":_  -- "Face_Ll":e [style=dashed]
    "Bb_Center":_ -- "Face_Ff":sw [style=dotted, label="opp"]
DOT2X2
else
  set -- "Uu:U:1:0:#FFFFFF" "Ll:L:0:1:#FF5800" "Ff:F:1:1:#009B48" "Rr:R:2:1:#B71234" "Bb:B:3:1:#0046AD" "Dd:D:1:2:#FFD500"
  off_x2=$((4 * N - 1))
  off_y2=$((3 * N - 1))
  for spec in "$@"; do
    IFS=":" read -r flabel face bx by color <<< "$spec"
    printf '\n    // Face %s (%dx%d)\n' "$flabel" "$N" "$N"
    r=0
    while [ "$r" -lt "$N" ]; do
      c=0
      while [ "$c" -lt "$N" ]; do
        x2=$((2 * (bx * N + c) - off_x2))
        y2=$((off_y2 - 2 * (by * N + r)))
        if [ $((x2 % 2)) -eq 0 ]; then x_str="$((x2 / 2)).0"; elif [ "$x2" -lt 0 ]; then x_str="-$(( (-x2) / 2 )).5"; else x_str="$((x2 / 2)).5"; fi
        if [ $((y2 % 2)) -eq 0 ]; then y_str="$((y2 / 2)).0"; elif [ "$y2" -lt 0 ]; then y_str="-$(( (-y2) / 2 )).5"; else y_str="$((y2 / 2)).5"; fi
        printf '    "%s_%d_%d" [label="%s%d,%d", fillcolor="%s", pos="%s,%s!"]\n' "$face" "$r" "$c" "$flabel" "$r" "$c" "$color" "$x_str" "$y_str"
        [ $((c + 1)) -lt "$N" ] && printf '    "%s_%d_%d":e -- "%s_%d_%d":w\n' "$face" "$r" "$c" "$face" "$r" "$((c + 1))"
        [ $((r + 1)) -lt "$N" ] && printf '    "%s_%d_%d":s -- "%s_%d_%d":n\n' "$face" "$r" "$c" "$face" "$((r + 1))" "$c"
        c=$((c + 1))
      done
      r=$((r + 1))
    done
  done
fi

echo "}"
