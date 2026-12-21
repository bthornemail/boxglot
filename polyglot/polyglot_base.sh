#!/usr/bin/env bash
set -euo pipefail

# ---------------------------------------------------------------------------
# polyglot_base.sh -- algorithmic base model for the encoding polyglotter
#
# The three build idioms, used deliberately:
#   <<'TAG'     quoted here-doc  -> literal DOT skeleton (no expansion)
#   <<TAG       open here-doc    -> dynamic DOT template (${var} expands)
#   <<< "$rec"  here-string      -> ONE record into `read`, or a data bridge
#
# NOTE: `cat <<< EOF` is NOT a here-doc.  It is a here-string containing the
# literal word "EOF" (this is the bug in charset.sh).  Multi-line data needs
# `cat <<'EOF' ... EOF`; single records need `<<< "$record"`.
#
# Base model:
#   COL_i = b >> 4 ; ROW_i = b & 0x0F ; INDEX_f = (COL_i << 4) | ROW_i
#   A_i = 7-bit plane = 1 A page | B_i = 8-bit plane = 2 A pages
#   C_i = 16-bit plane = 4 A pages | 1 A page = 72 units (72 DPI)
#   Zone: C0 <=0x1F, GL <=0x7F, C1 <=0x9F, else GR
#   UTF-8 length: 1 <=0x7F, 2 <=0x7FF, 3 <=0xFFFF, else 4
#
# Usage: polyglot_base.sh <N:2..16> [base_offset:0..255] [polyglot|cube] [U|B]
#   head face U  -> matches the first storyboard (Unicode on Uu)
#   head face B  -> matches your cross-section (Head: NRCS||UNICODE on Bb)
# ---------------------------------------------------------------------------

# --- 0. CLI ----------------------------------------------------------------
N="${1:-4}"
BASE="${2:-0}"
MODE="${3:-polyglot}"
HEAD_FACE="${4:-B}"

[[ "$N" =~ ^[0-9]+$ ]] && (( N >= 1 && N <= 64 )) || {
  echo "Usage: $0 <N:1..64> [base:0..255] [polyglot|cube] [U|B]" >&2; exit 1; }
[[ "$BASE" =~ ^[0-9]+$ ]] && (( BASE >= 0 && BASE <= 255 )) || {
  echo "base_offset must be 0..255" >&2; exit 1; }
[[ "$MODE" == polyglot || "$MODE" == cube ]] || {
  echo "mode must be polyglot or cube" >&2; exit 1; }
[[ "$HEAD_FACE" == U || "$HEAD_FACE" == B ]] || {
  echo "head face must be U or B" >&2; exit 1; }
  
# Drop-in addition to polyglot_base.sh (right after HEAD_FACE validation):
SLICE_MODE="${5:-auto}" # auto (clamps visual grid to 1..16 per layer) | full

if [[ "$SLICE_MODE" == "auto" && "$N" -gt 16 ]]; then
  LAYER_IDX=$(( (N - 1) / 16 ))          # 0..3 (4 nibble layers of 16)
  NIBBLE_Z=$(( (N - 1) % 4 ))            # 0..3 (z-axis of 4^3 nibble fractal)
  BASE=$(( (BASE + LAYER_IDX * 64) & 0xFF )) # Shift byte window by 64 (4^3) per layer
  RENDER_N=$(( ((N - 1) % 16) + 1 ))     # Visual grid stays safely within 1..16
else
  LAYER_IDX=0
  NIBBLE_Z=$(( (N - 1) % 4 ))
  RENDER_N="$N"
fi

# --- 1. Model constants ----------------------------------------------------
readonly BITS_A=7 BITS_B=8 BITS_C=16
readonly PAGES_A=1 PAGES_B=2 PAGES_C=4   # B = 2 A-pages, C = 4 A-pages
readonly UPT=72                           # Graphviz units per inch

# --- 2. Coordinate algebra (pure bash) -------------------------------------
coords() {                       # byte -> globals COL_i ROW_i INDEX_f
  local b=$(( $1 & 0xFF ))
  COL_i=$(( b >> 4 )); ROW_i=$(( b & 0x0F )); INDEX_f=$b
}
zone_of() {                      # byte -> global ZONE
  local b=$(( $1 & 0xFF ))
  if   (( b <= 0x1F )); then ZONE=C0
  elif (( b <= 0x7F )); then ZONE=GL
  elif (( b <= 0x9F )); then ZONE=C1
  else ZONE=GR
  fi
}
utf8_len() {                     # scalar -> global ULEN
  local cp="$1"
  if   (( cp <= 0x7F   )); then ULEN=1
  elif (( cp <= 0x7FF  )); then ULEN=2
  elif (( cp <= 0xFFFF )); then ULEN=3
  else ULEN=4
  fi
}
fmt_half() {                     # doubled integer -> global HF ("x.0"/"x.5")
  local v="$1"
  if   (( v % 2 == 0 )); then HF="$(( v / 2 )).0"
  elif (( v < 0 ));      then HF="-$(( (-v) / 2 )).5"
  else                        HF="$(( v / 2 )).5"
  fi
}
esc_var() {                      # DOT-safe string -> global ESCAPED (no fork)
  ESCAPED="$1"
  ESCAPED="${ESCAPED//\\/\\\\}"
  ESCAPED="${ESCAPED//\"/\\\"}"
}

# --- 3. ISO page geometry (here-string parses the preset) ------------------
# Each preset: ISO_I:CW:CH:BW:BH:AW:AH in 72-unit inch measures
if   (( N <= 3  )); then iso="4:16.5:11.7:15.2:10.7:13.9:9.8"
elif (( N <= 5  )); then iso="3:25.5:18.0:23.4:16.5:21.5:15.2"
elif (( N <= 8  )); then iso="2:39.4:27.8:36.1:25.5:33.1:23.4"
elif (( N <= 11 )); then iso="1:55.7:39.4:51.1:36.1:46.8:33.1"
else                     iso="0:78.8:55.7:72.2:51.1:66.2:46.8"
fi
IFS=: read -r ISO_I CW CH BW BH AW AH <<< "$iso"

# Compass anchors derived from the C_i frame (here-string from awk)
read -r NEG_HX POS_HX IN_NEG_X IN_POS_X NEG_HY POS_HY IN_NEG_Y IN_POS_Y LEGEND_Y <<< "$(
  awk -v cw="$CW" -v ch="$CH" -v aw="$AW" -v ah="$AH" 'BEGIN {
    hx = cw/2 - 0.55; hy = ch/2 - 0.55;
    ix = aw/2 - 0.45; iy = ah/2 - 0.45;
    printf "%.2f %.2f %.2f %.2f %.2f %.2f %.2f %.2f %.2f\n", \
           -hx, hx, -ix, ix, -hy, hy, -iy, iy, hy
  }'
)"

# --- 4. Decode table: Python here-doc -> here-string data bridge -----------
# 19 fields per record, joined by ASCII Unit Separator (a non-whitespace IFS,
# so empty fields survive `read`). Fields:
# b hex zone a0 a1 a2 a3 g437 cp0 u0 cp1 u1 cp2 u2 cp3 u3 knot delta ifs
declare -a R_HEX R_ZONE R_A0 R_A1 R_A2 R_A3 R_G437
declare -a R_CP0 R_U0 R_CP1 R_U1 R_CP2 R_U2 R_CP3 R_U3 R_KNOT R_DELTA R_IFS

decoded="$(python3 - "$BASE" "$N" <<'PY'
import sys
base, n = int(sys.argv[1]), int(sys.argv[2])

NRCS_DE = {0x40:'§', 0x5B:'Ä', 0x5C:'Ö', 0x5D:'Ü',
           0x7B:'ä', 0x7C:'ö', 0x7D:'ü', 0x7E:'ß'}
KNOT = {0x23, 0x24, 0x40, 0x5B, 0x5C, 0x5D, 0x5E, 0x60, 0x7B, 0x7C, 0x7D, 0x7E}
SI960 = {0x60 + i: chr(0x05D0 + i) for i in range(27)}
IFS = {0x09: 'HT', 0x0A: 'LF', 0x0D: 'CR', 0x20: 'SP'}
CP437_C0 = "␀☺☻♥♦♣♠•◘○◙♂♀♪♫☼►◄↕‼¶§▬↨↑↓→←∟↔▲▼"

def g437(b):
    if b < 0x20: return CP437_C0[b]
    if b == 0x7F: return '⌂'
    return bytes([b]).decode('cp437', errors='replace')

def g869(b):
    ch = bytes([b | 0x80]).decode('cp869', errors='replace')
    return ch if ch.isprintable() and ch != '\ufffd' else '·'

def ulen(cp):
    return 1 if cp <= 0x7F else 2 if cp <= 0x7FF else 3 if cp <= 0xFFFF else 4

def zone(b):
    return 'C0' if b <= 0x1F else 'GL' if b <= 0x7F else 'C1' if b <= 0x9F else 'GR'

for k in range(n * n):
    b  = (base + k) & 0xFF
    b7 = b & 0x7F
    a0 = chr(b7) if 0x20 <= b7 <= 0x7E else '·'
    a1 = NRCS_DE.get(b7, a0)
    a2 = SI960.get(b7, a0)
    a3 = g869(b7)
    c7 = g437(b)
    rec = [str(b), f"{b:02X}", zone(b), a0, a1, a2, a3, c7,
           f"{ord(c7):04X}", str(ulen(ord(c7))),
           f"{ord(a1):04X}", str(ulen(ord(a1))),
           f"{ord(a2):04X}", str(ulen(ord(a2))),
           f"{ord(a3):04X}", str(ulen(ord(a3))),
           "1" if b7 in KNOT else "0",
           "1" if b7 in NRCS_DE else "0",
           IFS.get(b, '-')]
    print('\037'.join(x.replace('\037', ' ').replace('\n', ' ').replace('\r', ' ') for x in rec))
PY
)"

while IFS=$'\037' read -r b hex zone a0 a1 a2 a3 g437 cp0 u0 cp1 u1 cp2 u2 cp3 u3 knot delta ifs; do
  R_HEX[b]="$hex";   R_ZONE[b]="$zone"
  esc_var "$a0"; R_A0[b]="$ESCAPED"
  esc_var "$a1"; R_A1[b]="$ESCAPED"
  esc_var "$a2"; R_A2[b]="$ESCAPED"
  esc_var "$a3"; R_A3[b]="$ESCAPED"
  esc_var "$g437"; R_G437[b]="$ESCAPED"
  R_CP0[b]="$cp0"; R_U0[b]="$u0"
  R_CP1[b]="$cp1"; R_U1[b]="$u1"
  R_CP2[b]="$cp2"; R_U2[b]="$u2"
  R_CP3[b]="$cp3"; R_U3[b]="$u3"
  R_KNOT[b]="$knot"; R_DELTA[b]="$delta"; R_IFS[b]="$ifs"

  # Cross-check the Python decoder against the pure-bash model algebra.
  zone_of "$b"
  [[ "$ZONE" == "$zone" ]] || { echo "zone mismatch at 0x$hex" >&2; exit 1; }
  utf8_len "$((16#$cp0))"
  [[ "$ULEN" == "$u0" ]] || { echo "utf8 mismatch at 0x$hex" >&2; exit 1; }
done <<< "$decoded"

# --- 5. Per-cell payload selection -----------------------------------------
payload() {
  local face="$1" b="$2" tag=""
  case "$face" in
    "$HEAD_FACE")
      if   [[ "${R_KNOT[b]}"  == 1 ]]; then tag="⌘"     # national slot
      elif [[ "${R_DELTA[b]}" == 1 ]]; then tag="◆"     # DE override
      fi
      printf '\\nHEAD:%s|U+%s(%sB)%s' "${R_A1[b]}" "${R_CP1[b]}" "${R_U1[b]}" "$tag"
      ;;
    U|B)  # the non-head member of {U,B} is the C0/C1 zone bridge
      printf '\\n0x%s[%s]' "${R_HEX[b]}" "${R_ZONE[b]}"
      ;;
    L) printf '\\n960:%s(U+%s,%sB)' "${R_A2[b]}" "${R_CP2[b]}" "${R_U2[b]}" ;;
    F)
      [[ "${R_IFS[b]}" != "-" ]] && tag=" [\$IFS:${R_IFS[b]}]"
      printf '\\n437:%s(U+%s,%sB)%s' "${R_G437[b]}" "${R_CP0[b]}" "${R_U0[b]}" "$tag"
      ;;
    R)
      [[ "${R_KNOT[b]}" == 1 ]] && tag="⌘"
      printf '\\n646:%s(U+%s,%sB)%s' "${R_A1[b]}" "${R_CP1[b]}" "${R_U1[b]}" "$tag"
      ;;
    D) printf '\\n869:%s(U+%s,%sB)' "${R_A3[b]}" "${R_CP3[b]}" "${R_U3[b]}" ;;
  esac
}

emit_compass() {
  local id="$1" x1="$2" y1="$3" p1="$4" x2="$5" y2="$6" p2="$7" title="$8"
  cat <<EOF
    "${id}_1" [shape=circle, width=0.55, label="${title}\\nCW", fillcolor="#F4F4F4", pos="${x1},${y1}!"]
    "${id}_2" [shape=circle, width=0.55, label="${title}\\nCCW", fillcolor="#DCDCDC", pos="${x2},${y2}!"]
    "${id}_1":${p1} -- "${id}_2":${p2} [penwidth=2.2, color="#222222"]
EOF
}

# --- 6. Emit: literal skeleton ---------------------------------------------
cat <<'DOTHEAD'
graph PolyglotBase {
    layout=neato
    charset="UTF-8"
DOTHEAD

# --- 7. Emit: dynamic header + legend (open here-docs) ---------------------
cat <<EOF
    dpi=$UPT
    size="${CW},${CH}!"
    page="${CW},${CH}"
    splines=false
    node [shape=box, style=filled, width=1.0, height=1.0, fixedsize=shape, fontsize=8, fontname="DejaVu Sans Mono"]
    "MODEL_Legend" [shape=note, width=5.2, height=1.25, fillcolor="#FFFBE6", pos="0,${LEGEND_Y}!", label="ALGORITHMIC BASE MODEL | N=${N} | base=0x$(printf '%02X' "$BASE") | head=${HEAD_FACE}\\nA_i:${BITS_A}bit/${PAGES_A}p  B_i:${BITS_B}bit/${PAGES_B}p  C_i:${BITS_C}bit/${PAGES_C}p | unit=${UPT}u\\nINDEX_f=(COL_i<<4)|ROW_i | C0/GL/C1/GR | UTF8:1/2/3/4B"]
EOF

emit_compass "NW" "$NEG_HX" "$POS_HY" "se" "$IN_NEG_X" "$IN_POS_Y" "nw" "NW"
emit_compass "NE" "$IN_POS_X" "$IN_POS_Y" "ne" "$POS_HX" "$POS_HY" "sw" "NE"
emit_compass "SW" "$NEG_HX" "$NEG_HY" "ne" "$IN_NEG_X" "$IN_NEG_Y" "sw" "SW"
emit_compass "SE" "$IN_POS_X" "$IN_NEG_Y" "se" "$POS_HX" "$NEG_HY" "nw" "SE"

cat <<'DOTFRAME'
    "NW_1":e -- "NE_2":w [style=dashed, color="#888888", label="C_i North / Head: NRCS||UNICODE"]
    "NE_2":s -- "SE_2":n [style=dashed, color="#888888", label="C_i East"]
    "SE_2":w -- "SW_1":e [style=dashed, color="#888888", label="C_i South / Tail: 437,646,869,960 || C0,C1"]
    "SW_1":n -- "NW_1":s [style=dashed, color="#888888", label="C_i West"]
DOTFRAME

# --- 8. Emit: face grid (loop + printf, specs parsed via here-strings) -----
off_x2=$(( 4 * N - 1 )); off_y2=$(( 3 * N - 1 ))

set -- \
  "Uu:U:1:0:#FFFFFF:black" \
  "Ll:L:0:1:#FF5800:black" \
  "Ff:F:1:1:#009B48:white" \
  "Rr:R:2:1:#B71234:white" \
  "Bb:B:3:1:#0046AD:white" \
  "Dd:D:1:2:#FFD500:black"

for spec in "$@"; do
  IFS=: read -r flabel face bx by fill fg <<< "$spec"
  coords "$(( BASE & 0xFF ))"
  printf '\n    // Face %s (%dx%d) block(%s,%s) first=(COL %X,ROW %X)\n' \
    "$flabel" "$N" "$N" "$bx" "$by" "$COL_i" "$ROW_i"
  for ((r = 0; r < N; r++)); do
    for ((c = 0; c < N; c++)); do
      x2=$(( 2 * (bx * N + c) - off_x2 ))
      y2=$(( off_y2 - 2 * (by * N + r) ))
      fmt_half "$x2"; xstr="$HF"
      fmt_half "$y2"; ystr="$HF"

      b=$(( (BASE + r * N + c) & 0xFF ))
      pl=""
      [[ "$MODE" == polyglot ]] && pl="$(payload "$face" "$b")"

      fill2="$fill"
      if   [[ "$face" == F && "${R_IFS[b]}"  != "-" ]]; then fill2="#74C69D"
      elif [[ "$face" == R && "${R_KNOT[b]}" == 1  ]]; then fill2="#FF758F"
      elif [[ "$face" == "$HEAD_FACE" && "${R_KNOT[b]}" == 1 ]]; then fill2="#FFD3A5"
      fi

      printf '    "%s_%d_%d" [label="%s%d,%d%s", fillcolor="%s", fontcolor="%s", pos="%s,%s!"]\n' \
        "$face" "$r" "$c" "$flabel" "$r" "$c" "$pl" "$fill2" "$fg" "$xstr" "$ystr"
      if (( c + 1 < N )); then
        printf '    "%s_%d_%d":e -- "%s_%d_%d":w\n' \
          "$face" "$r" "$c" "$face" "$r" "$((c + 1))"
      fi
      if (( r + 1 < N )); then
        printf '    "%s_%d_%d":s -- "%s_%d_%d":n\n' \
          "$face" "$r" "$c" "$face" "$((r + 1))" "$c"
      fi
    done
  done
done

# --- 9. Emit: topological fold seams --------------------------------------
cat <<'DOTSEAMS'

    // Inter-face folding seams
DOTSEAMS
for ((i = 0; i < N; i++)); do
  printf '    "U_%d_%d":s -- "F_0_%d":n [style=dashed, color="#555555"]\n' "$((N-1))" "$i" "$i"
  printf '    "F_%d_%d":s -- "D_0_%d":n [style=dashed, color="#555555"]\n' "$((N-1))" "$i" "$i"
  printf '    "L_%d_%d":e -- "F_%d_0":w [style=dashed, color="#555555"]\n' "$i" "$((N-1))" "$i"
  printf '    "F_%d_%d":e -- "R_%d_0":w [style=dashed, color="#555555"]\n' "$i" "$((N-1))" "$i"
  printf '    "R_%d_%d":e -- "B_%d_0":w [style=dashed, color="#555555"]\n' "$i" "$((N-1))" "$i"
done

cat <<'DOTFOOT'
}
DOTFOOT
