#!/usr/bin/env bash
set -euo pipefail

N="${1:-3}"
MOVE="${2:-2Fw'}"
MODE="${3:-polyglot}"   # "polyglot" (encoding planes + compass) or "cube" (pure cube coords)
BASE_OFFSET="${4:-0}"    # Starting byte offset for polyglot mode (e.g., 0 for C0+$IFS, 96 for 0x60)

if ! [[ "$N" =~ ^[0-9]+$ ]] || [ "$N" -lt 2 ] || [ "$N" -gt 15 ]; then
  echo "Usage: $0 <N: 2..15> [move_notation] [polyglot|cube] [base_offset]" >&2
  exit 1
fi

# 1. Parse WCA/SiGN Move Notation: [Depth_C][Face][Wide_B][Dir_A]
move_re="^([1-9][0-9]*)?([FURBLDfurbl])(w)?([2'])?$"
if [[ "$MOVE" =~ $move_re ]]; then
  DEPTH_C="${BASH_REMATCH[1]:-1}"
  RAW_FACE="${BASH_REMATCH[2]}"
  FACE_CORE="${RAW_FACE^^}"
  if [ -n "${BASH_REMATCH[3]}" ] || [[ "$RAW_FACE" =~ [a-z] ]]; then
    WIDE_B="w"
    [ "$DEPTH_C" -eq 1 ] && DEPTH_C=2
  else
    WIDE_B="-"
  fi
  DIR_A="${BASH_REMATCH[4]:-CW}"
else
  DEPTH_C="1"; FACE_CORE="F"; WIDE_B="-"; DIR_A="CW"
fi

# 2. ISO A_i / B_i / C_i Paper Scaling (72 DPI inch units, 1:sqrt(2) aspect ratio)
# Guarantees 4N x 3N net fits strictly inside A_i inner margin without colliding with compass nodes
if [ "$N" -le 3 ]; then
  ISO_I=4; CW=16.5; CH=11.7; BW=15.2; BH=10.7; AW=13.9; AH=9.8
elif [ "$N" -le 5 ]; then
  ISO_I=3; CW=25.5; CH=18.0; BW=23.4; BH=16.5; AW=21.5; AH=15.2
elif [ "$N" -le 8 ]; then
  ISO_I=2; CW=39.4; CH=27.8; BW=36.1; BH=25.5; AW=33.1; AH=23.4
elif [ "$N" -le 11 ]; then
  ISO_I=1; CW=55.7; CH=39.4; BW=51.1; BH=36.1; AW=46.8; AH=33.1
else
  ISO_I=0; CW=78.8; CH=55.7; BW=72.2; BH=51.1; AW=66.2; AH=46.8
fi

# Compute symmetric half-extents using awk for exact floating-point centering
read -r NEG_HX POS_HX IN_NEG_X IN_POS_X NEG_HY POS_HY IN_NEG_Y IN_POS_Y LEGEND_Y <<< "$(
  awk -v cw="$CW" -v ch="$CH" -v aw="$AW" -v ah="$AH" 'BEGIN {
    hx = cw/2 - 0.55; hy = ch/2 - 0.55;
    ix = aw/2 - 0.45; iy = ah/2 - 0.45;
    ly = hy;
    printf "%.2f %.2f %.2f %.2f %.2f %.2f %.2f %.2f %.2f\n", -hx, hx, -ix, ix, -hy, hy, -iy, iy, ly
  }'
)"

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
    splines=true
    node [shape=box, style=filled, width=1.0, height=1.0, fixedsize=true, fontsize=8, fontname="DejaVu Sans Mono"]
    "ISO_Legend" [shape=note, width=4.6, height=1.15, fillcolor="#FFFBE6", pos="0,${LEGEND_Y}!", label="Move: ${MOVE} (Face ${FACE_CORE}) | Mode: ${MODE}\\nISO C_${ISO_I}(${CW}x${CH}) > B_${ISO_I}(${BW}x${BH}) > A_${ISO_I}(${AW}x${AH})\\nDepth C:${DEPTH_C} | Wide B:${WIDE_B} | Dir A:${DIR_A} | Base:0x$(printf '%02X' "$BASE_OFFSET")"]
DOTHEAD

emit_border_compass "NW" "$NEG_HX" "$POS_HY" "se" "$IN_NEG_X" "$IN_POS_Y" "nw" "NW"
emit_border_compass "NE" "$IN_POS_X" "$IN_POS_Y" "ne" "$POS_HX" "$POS_HY" "sw" "NE"
emit_border_compass "SW" "$NEG_HX" "$NEG_HY" "ne" "$IN_NEG_X" "$IN_NEG_Y" "sw" "SW"
emit_border_compass "SE" "$IN_POS_X" "$IN_NEG_Y" "se" "$POS_HX" "$NEG_HY" "nw" "SE"

cat << 'DOTFRAME'
    "NW_1":e -- "NE_2":w [style=dashed, color="#888888", label="C_i North (Head: NRCS || UNICODE)"]
    "NE_2":s -- "SE_2":n [style=dashed, color="#888888", label="C_i East"]
    "SE_2":w -- "SW_1":e [style=dashed, color="#888888", label="C_i South (Tail: 437,646,869,960 || C0,C1)"]
    "SW_1":n -- "NW_1":s [style=dashed, color="#888888", label="C_i West"]
DOTFRAME

if [ "$N" -eq 2 ]; then
  cat << 'DOT2X2'
    "B_0_0" [label="Bb 0,0\n0x00", fillcolor="#0046AD", fontcolor="white", pos="-0.5,0.5!"]
    "B_0_1" [label="Bb 0,1\n0x01", fillcolor="#0046AD", fontcolor="white", pos="0.5,0.5!"]
    "B_1_0" [label="Bb 1,0\n0x02", fillcolor="#0046AD", fontcolor="white", pos="-0.5,-0.5!"]
    "B_1_1" [label="Bb 1,1\n0x03", fillcolor="#0046AD", fontcolor="white", pos="0.5,-0.5!"]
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
    "Face_Uu" [label="Uu\nUNICODE", fillcolor="#FFFFFF", pos="0,2.5!"]
    "Face_Rr" [label="Rr\nNRCS/646", fillcolor="#B71234", fontcolor="white", pos="2.8,0!"]
    "Face_Dd" [label="Dd\nCP869", fillcolor="#FFD500", pos="0,-2.5!"]
    "Face_Ll" [label="Ll\nSI 960", fillcolor="#FF5800", pos="-2.8,0!"]
    "Face_Ff" [label="Ff\nCP437", fillcolor="#009B48", fontcolor="white", pos="2.3,2.3!"]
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
  # Delegate N>=3 grid generation to Python for exact half-integer coordinates + encoding cell lookups
  python3 - "$N" "$FACE_CORE" "$DEPTH_C" "$MODE" "$BASE_OFFSET" << 'PY'
import sys

N = int(sys.argv[1])
FACE_CORE = sys.argv[2]
DEPTH_C = int(sys.argv[3])
MODE = sys.argv[4]
BASE = int(sys.argv[5])

NRCS_DE = {0x40: '§', 0x5B: 'Ä', 0x5C: 'Ö', 0x5D: 'Ü', 0x7B: 'ä', 0x7C: 'ö', 0x7D: 'ü', 0x7E: 'ß'}
SI_960 = {0x60 + i: chr(0x05D0 + i) for i in range(27)}
CP437_C0 = "␀☺☻♥♦♣♠•◘○◙♂♀♪♫☼►◄↕‼¶§▬↨↑↓→←∟↔▲▼"
IFS_TAGS = {0x09: "HT:$IFS", 0x0A: "LF:$IFS", 0x20: "SP:$IFS"}

def cp437_vis(b):
    if b < 0x20: return CP437_C0[b]
    if b == 0x7F: return "⌂"
    return bytes([b]).decode("cp437")

def cell_payload(face, b):
    if MODE == "cube":
        return ""
    b7 = b & 0x7F
    if face == "U":   # Head: UNICODE scalar + UTF-8 ByteLength
        ch = cp437_vis(b)
        return f"\\nU+{ord(ch):04X} ({len(ch.encode('utf-8'))}B)"
    elif face == "L": # Left: SI 960 (Hebrew control group)
        ch = SI_960.get(b7, cp437_vis(b7) if b7 >= 0x20 else f"C0:{b7:02X}")
        return f"\\n960:{ch}"
    elif face == "F": # Front: CP437 (Self-describing C0 + $IFS)
        tag = f" [{IFS_TAGS[b]}]" if b in IFS_TAGS else ""
        return f"\\n437:{cp437_vis(b)}{tag}"
    elif face == "R": # Right: DEC NRCS / ISO 646 (Bowen-knot ⌘)
        if b7 in NRCS_DE:
            return f"\\nNRCS:{NRCS_DE[b7]}⌘"
        ch = cp437_vis(b7) if b7 >= 0x20 else f"C0:{b7:02X}"
        return f"\\n646:{ch}"
    elif face == "B": # Back: Binary mask & C0/GL/C1/GR zone
        zone = "C0" if b < 0x20 else ("GL" if b < 0x80 else ("C1" if b < 0xA0 else "GR"))
        return f"\\n0x{b:02X}[{zone}]"
    elif face == "D": # Bottom: CP869 (Greek + Box control group)
        b8 = b | 0x80
        ch = bytes([b8]).decode("cp869", errors="replace")
        vis = ch if (ch.isprintable() and ch != "\ufffd") else f"C1:{b8:02X}"
        return f"\\n869:{vis}"
    return ""

# Face specs: (Label, ID, bx, by, fillcolor, fontcolor)
FACES = [
    ("Uu", "U", 1, 0, "#FFFFFF", "black"),
    ("Ll", "L", 0, 1, "#FF5800", "black"),
    ("Ff", "F", 1, 1, "#009B48", "white"),
    ("Rr", "R", 2, 1, "#B71234", "white"),
    ("Bb", "B", 3, 1, "#0046AD", "white"),
    ("Dd", "D", 1, 2, "#FFD500", "black"),
]

off_x2 = 4 * N - 1
off_y2 = 3 * N - 1

def fmt_half(val2):
    if val2 % 2 == 0: return f"{val2 // 2}.0"
    return f"-{(-val2) // 2}.5" if val2 < 0 else f"{val2 // 2}.5"

for flabel, face, bx, by, color, fcolor in FACES:
    print(f"\n    // Face {flabel} ({N}x{N})")
    for r in range(N):
        for c in range(N):
            x2 = 2 * (bx * N + c) - off_x2
            y2 = off_y2 - 2 * (by * N + r)
            idx = (BASE + r * N + c) & 0xFF
            extra = cell_payload(face, idx).replace('"', '\\"')

            # Highlight active MOVE face & slice depth (e.g., 2Fw' highlights F + adjacent slice ring)
            pen = "1.0"
            bcolor = "#222222"
            if face == FACE_CORE:
                pen = "2.8"
                bcolor = "#000000"
            elif DEPTH_C > 1:
                # Highlight adjacent slice layers touching FACE_CORE
                if FACE_CORE == "F" and (
                    (face == "U" and r >= N - (DEPTH_C - 1)) or
                    (face == "D" and r < (DEPTH_C - 1)) or
                    (face == "L" and c >= N - (DEPTH_C - 1)) or
                    (face == "R" and c < (DEPTH_C - 1))
                ):
                    pen = "2.4"
                    bcolor = "#111111"

            print(
                f'    "{face}_{r}_{c}" [label="{flabel}{r},{c}{extra}", '
                f'fillcolor="{color}", fontcolor="{fcolor}", '
                f'penwidth={pen}, color="{bcolor}", '
                f'pos="{fmt_half(x2)},{fmt_half(y2)}!"]'
            )
            if c + 1 < N:
                print(f'    "{face}_{r}_{c}":e -- "{face}_{r}_{c+1}":w')
            if r + 1 < N:
                print(f'    "{face}_{r}_{c}":s -- "{face}_{r+1}_{c}":n')

Use code with caution.

Topological folding seams between cube net faces

print("\n    // Inter-face folding seams")
for i in range(N):
print(f'    "U_{N-1}{i}":s -- "F_0{i}":n [style=dashed, color="#555555"]')
print(f'    "F_{N-1}{i}":s -- "D_0{i}":n [style=dashed, color="#555555"]')
print(f'    "L_{i}{N-1}":e -- "F{i}0":w [style=dashed, color="#555555"]')
print(f'    "F{i}{N-1}":e -- "R{i}0":w [style=dashed, color="#555555"]')
print(f'    "R{i}{N-1}":e -- "B{i}_0":w [style=dashed, color="#555555"]')
PY
fi
echo "}"

