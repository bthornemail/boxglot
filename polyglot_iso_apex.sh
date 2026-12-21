#!/usr/bin/env bash
set -euo pipefail

# ===========================================================================
# polyglot_iso_apex.sh — Unified ISO A/C/B Multi-Cross & 6-Charset Generator
#
# Architecture:
#   - Series A (1 cross)  -> Prime Delimiter 23   | 0023168100000000 (n - 1)
#   - Series C (2 crosses)-> Prime Delimiter 4567 | 4567168100000000 (n, geom mean)
#   - Series B (4 crosses)-> Prime Delimiter 89   | 0089168100000000 (n + 1, full 256B)
#   - Sentinel Anchor     -> 10000168100000000n (41^2 * 10^8)
#   - Grid Clamp          -> N = 1..16 per cross (zero neato segfaults)
#
# Usage:
#   ./polyglot_iso_apex.sh [A|C|B] [iso_i:0..10] [N:1..16] [base:0..255] [polyglot|cube] [U|B]
#
# Examples:
#   ./polyglot_iso_apex.sh A 4 4 0 polyglot B | neato -Tsvg -o apex_A4.svg
#   ./polyglot_iso_apex.sh C 4 4 0 polyglot B | neato -Tsvg -o apex_C4.svg
#   ./polyglot_iso_apex.sh B 4 8 0 polyglot B | neato -Tsvg -o apex_B4_full256.svg
# ===========================================================================

SERIES="${1:-B}"          # A = 1 cross (23), C = 2 crosses (4567), B = 4 crosses (89)
ISO_I="${2:-4}"           # ISO index 0..10 (default 4: A4 / C4 / B4)
N="${3:-4}"               # Per-cross grid dimension 1..16 (for B & N=8: 4 * 64 = 256 bytes!)
BASE="${4:-0}"            # Starting byte offset 0..255
MODE="${5:-polyglot}"     # polyglot | cube
HEAD_FACE="${6:-B}"       # U | B

# --- 0. Validate Inputs ----------------------------------------------------
[[ "$SERIES" =~ ^[ACB]$ ]] || {
  echo "Usage: $0 [A|C|B] [iso_i:0..10] [N:1..16] [base:0..255] [polyglot|cube] [U|B]" >&2
  exit 1
}
[[ "$ISO_I" =~ ^[0-9]+$ ]] && (( ISO_I >= 0 && ISO_I <= 10 )) || {
  echo "Error: iso_i must be 0..10" >&2; exit 1
}
[[ "$N" =~ ^[0-9]+$ ]] && (( N >= 1 && N <= 16 )) || {
  echo "Error: N must be 1..16 per cross (prevents Graphviz neato segfaults)" >&2; exit 1
}
[[ "$BASE" =~ ^[0-9]+$ ]] && (( BASE >= 0 && BASE <= 255 )) || {
  echo "Error: base must be 0..255" >&2; exit 1
}
[[ "$MODE" == "polyglot" || "$MODE" == "cube" ]] || {
  echo "Error: mode must be polyglot or cube" >&2; exit 1
}
[[ "$HEAD_FACE" == "U" || "$HEAD_FACE" == "B" ]] || {
  echo "Error: head face must be U or B" >&2; exit 1
}

# --- 1. ISO Portrait Dimensions (inches @ 72 DPI) & Series Mapping ---------
readonly UPT=72
readonly SENTINEL="10000168100000000"

declare -A ISO_A=(
  [0]="33.1:46.8" [1]="23.4:33.1" [2]="16.5:23.4" [3]="11.7:16.5" [4]="8.3:11.7"
  [5]="5.8:8.3"   [6]="4.1:5.8"   [7]="2.9:4.1"   [8]="2.0:2.9"   [9]="1.5:2.0" [10]="1.0:1.5"
)
declare -A ISO_C=(
  [0]="36.1:51.1" [1]="25.5:36.1" [2]="18.0:25.5" [3]="12.8:18.0" [4]="9.0:12.8"
  [5]="6.4:9.0"   [6]="4.5:6.4"   [7]="3.2:4.5"   [8]="2.2:3.2"   [9]="1.6:2.2" [10]="1.1:1.6"
)
declare -A ISO_B=(
  [0]="39.4:55.7" [1]="27.8:39.4" [2]="19.7:27.8" [3]="13.9:19.7" [4]="9.8:13.9"
  [5]="6.9:9.8"   [6]="4.9:6.9"   [7]="3.5:4.9"   [8]="2.4:3.5"   [9]="1.7:2.4" [10]="1.2:1.7"
)

case "$SERIES" in
  A) CROSSES=1; PRIME_TAG="23";   SERIES_ROLE="n-1 (Inner)";   DIMS="${ISO_A[$ISO_I]}" ;;
  C) CROSSES=2; PRIME_TAG="4567"; SERIES_ROLE="n (Geom Mean)"; DIMS="${ISO_C[$ISO_I]}" ;;
  B) CROSSES=4; PRIME_TAG="89";   SERIES_ROLE="n+1 (Outer)";   DIMS="${ISO_B[$ISO_I]}" ;;
esac

IFS=: read -r SHORT_IN LONG_IN <<< "$DIMS"
SHARD_BCD="$(printf '%04d168100000000' "$PRIME_TAG")"

# --- 2. Pure-Bash Coordinate & Zone Algebra --------------------------------
zone_of() {
  local b=$(( $1 & 0xFF ))
  if   (( b <= 0x1F )); then ZONE=C0
  elif (( b <= 0x7F )); then ZONE=GL
  elif (( b <= 0x9F )); then ZONE=C1
  else ZONE=GR
  fi
}

utf8_len() {
  local cp="$1"
  if   (( cp <= 0x7F   )); then ULEN=1
  elif (( cp <= 0x7FF  )); then ULEN=2
  elif (( cp <= 0xFFFF )); then ULEN=3
  else ULEN=4
  fi
}

esc_var() {
  ESCAPED="$1"
  ESCAPED="${ESCAPED//\\/\\\\}"
  ESCAPED="${ESCAPED//\"/\\\"}"
}

# --- 3. Decode All 256 Bytes (0x00..0xFF) via Python Data Bridge -----------
declare -a R_HEX R_ZONE R_A0 R_A1 R_A2 R_A3 R_G437
declare -a R_CP0 R_U0 R_CP1 R_U1 R_CP2 R_U2 R_CP3 R_U3 R_KNOT R_DELTA R_IFS

decoded="$(python3 - <<'PY'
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

for b in range(256):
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

  zone_of "$b"
  [[ "$ZONE" == "$zone" ]] || { echo "zone mismatch at 0x$hex" >&2; exit 1; }
  utf8_len "$((16#$cp0))"
  [[ "$ULEN" == "$u0" ]] || { echo "utf8 mismatch at 0x$hex" >&2; exit 1; }
done <<< "$decoded"

# --- 4. Per-Cell Polyglot Payload Formatter --------------------------------
payload() {
  local face="$1" b="$2" tag=""
  case "$face" in
    "$HEAD_FACE")
      if   [[ "${R_KNOT[b]}"  == 1 ]]; then tag="⌘"
      elif [[ "${R_DELTA[b]}" == 1 ]]; then tag="◆"
      fi
      printf '\\nHEAD:%s|U+%s(%sB)%s' "${R_A1[b]}" "${R_CP1[b]}" "${R_U1[b]}" "$tag"
      ;;
    U|B)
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

# --- 5. Compute Canvas Geometry & Emit DOT Header --------------------------
read -r HX HY LEG_Y TILE_SIZE FONT_SZ <<< "$(
  awk -v w="$LONG_IN" -v h="$SHORT_IN" -v n="$N" -v cx="$CROSSES" 'BEGIN {
    hx = w/2.0 - 0.55;
    hy = h/2.0 - 0.55;
    cols = (cx == 1) ? 4*n : 8*n + 1;
    rows = (cx <= 2) ? 3*n : 6*n + 1;
    ts_w = (w - 1.6) / cols;
    ts_h = (h - 2.0) / rows;
    ts = (ts_w < ts_h) ? ts_w : ts_h;
    if (ts > 1.0) ts = 1.0;
    if (ts < 0.35) ts = 0.35;
    fs = (ts >= 0.8) ? 7.5 : (ts >= 0.55 ? 6.0 : 4.5);
    printf "%.2f %.2f %.2f %.3f %.1f\n", hx, hy, hy - 0.35, ts, fs
  }'
)"

cat <<EOF
graph PolyglotISOApex {
    layout=neato
    charset="UTF-8"
    dpi=$UPT
    size="${LONG_IN},${SHORT_IN}!"
    page="${LONG_IN},${SHORT_IN}"
    splines=true
    sep="+0.01"
    overlap=true

    node [
        shape=box,
        style=filled,
        width=${TILE_SIZE},
        height=${TILE_SIZE},
        margin="0.02,0.02",
        fixedsize=true,
        fontsize=${FONT_SZ},
        fontname="DejaVu Sans Mono"
    ]

    "APEX_Legend" [
        shape=note,
        width=5.8,
        height=1.15,
        fillcolor="#FFFBE6",
        fontsize=8,
        pos="0,${LEG_Y}!",
        label="ISO ${SERIES}${ISO_I} (${LONG_IN}x${SHORT_IN}in @ ${UPT}dpi) | ${SERIES_ROLE} | Crosses=${CROSSES} | N=${N} | head=${HEAD_FACE}\\nPrime Delimiter=${PRIME_TAG} (23|4567|89) | Sentinel=${SENTINEL}n | BCD=0x${SHARD_BCD}\\nStride=64B (4^3 Nibble Fractal) per Cross | Base=0x$(printf '%02X' "$BASE")"
    ]

    "NW_1" [shape=circle, width=0.5, fontsize=7, label="NW\\nCW",  fillcolor="#F4F4F4", pos="-${HX},${HY}!"]
    "NE_2" [shape=circle, width=0.5, fontsize=7, label="NE\\nCCW", fillcolor="#DCDCDC", pos="${HX},${HY}!"]
    "SW_1" [shape=circle, width=0.5, fontsize=7, label="SW\\nCW",  fillcolor="#F4F4F4", pos="-${HX},-${HY}!"]
    "SE_2" [shape=circle, width=0.5, fontsize=7, label="SE\\nCCW", fillcolor="#DCDCDC", pos="${HX},-${HY}!"]

    "NW_1":e -- "NE_2":w [style=dashed, color="#888888", label="A < C < B (n-1 < n < n+1)"]
    "NE_2":s -- "SE_2":n [style=dashed, color="#888888"]
    "SE_2":w -- "SW_1":e [style=dashed, color="#888888", label="437 | 646 | 869 | 960 || C0,C1"]
    "SW_1":n -- "NW_1":s [style=dashed, color="#888888"]
EOF

# --- 6. Emit 1 (A), 2 (C), or 4 (B) Unfolded Polyglot Crosses --------------
set -- \
  "Uu:U:1:0:#FFFFFF:black" \
  "Ll:L:0:1:#FF5800:black" \
  "Ff:F:1:1:#009B48:white" \
  "Rr:R:2:1:#B71234:white" \
  "Bb:B:3:1:#0046AD:white" \
  "Dd:D:1:2:#FFD500:black"

for (( k=0; k<CROSSES; k++ )); do
  # Advance base byte offset by 64 (4^3 nibble fractal) per cross quadrant
  CROSS_BASE=$(( (BASE + k * 64) & 0xFF ))
  CROSS_BCD="$(printf '%04d1681%08d' "$PRIME_TAG" "$(( k * 23456789 ))")"

printf '\n    // === Cross %d (Base=0x%02X, BCD=0x%s) ===\n' "$k" "$CROSS_BASE" "$CROSS_BCD"
for spec in "$@"; do
IFS=: read -r flabel face bx by fill fg <<< "$spec"
for (( r=0; r<N; r++ )); do
for (( c=0; c<N; c++ )); do
read -r xstr ystr <<< "$(
awk -v k="$k" -v cx="$CROSSES" -v bx="$bx" -v by="$by" -v n="$N" -v r="$r" -v c="$c" -v ts="$TILE_SIZE" 'BEGIN {
qx = 0; qy = 0;
if (cx == 2) {
qx = (k == 0) ? -(2.1 * n) : (2.1 * n);
} else if (cx == 4) {
qx = (k % 2 == 0) ? -(2.1 * n) : (2.1 * n);
qy = (k < 2) ? (1.6 * n) : -(1.6 * n);
}
px = (qx + (bx * n + c) - 2.0 * n + 0.5) * ts;
py = (qy + 1.5 * n - (by * n + r) - 0.5) * ts - 0.25;
printf "%.2f %.2f\n", px, py
}'
)"
b=$(( (CROSS_BASE + r * N + c) & 0xFF ))
pl=""
[[ "$MODE" == "polyglot" ]] && pl="$(payload "$face" "$b")"
fill2="$fill"
if   [[ "$face" == "F" && "${R_IFS[b]}"  != "-" ]]; then fill2="#74C69D"
elif [[ "$face" == "R" && "${R_KNOT[b]}" == "1" ]]; then fill2="#FF758F"
elif [[ "$face" == "$HEAD_FACE" && "${R_KNOT[b]}" == "1" ]]; then fill2="#FFD3A5"
fi
printf '    "X%d_%s_%d_%d" [label="X%d:%s%d,%d%s", fillcolor="%s", fontcolor="%s", pos="%s,%s!"]\n' "$k" "$face" "$r" "$c" "$k" "$flabel" "$r" "$c" "$pl" "$fill2" "$fg" "$xstr" "$ystr"
if (( c + 1 < N )); then
printf '    "X%d_%s_%d_%d":e -- "X%d_%s_%d_%d":w\n' "$k" "$face" "$r" "$c" "$k" "$face" "$r" "$((c + 1))"
fi
if (( r + 1 < N )); then
printf '    "X%d_%s_%d_%d":s -- "X%d_%s_%d_%d":n\n' "$k" "$face" "$r" "$c" "$k" "$face" "$((r + 1))" "$c"
fi
done
done
done

# Inter-face folding seams per cross

for (( i=0; i<N; i++ )); do
printf '    "X%d_U_%d_%d":s -- "X%d_F_0_%d":n [style=dashed, color="#555555"]\n' "$k" "$((N-1))" "$i" "$k" "$i"
printf '    "X%d_F_%d_%d":s -- "X%d_D_0_%d":n [style=dashed, color="#555555"]\n' "$k" "$((N-1))" "$i" "$k" "$i"
printf '    "X%d_L_%d_%d":e -- "X%d_F_%d_0":w [style=dashed, color="#555555"]\n' "$k" "$i" "$((N-1))" "$k" "$i"
printf '    "X%d_F_%d_%d":e -- "X%d_R_%d_0":w [style=dashed, color="#555555"]\n' "$k" "$i" "$((N-1))" "$k" "$i"
printf '    "X%d_R_%d_%d":e -- "X%d_B_%d_0":w [style=dashed, color="#555555"]\n' "$k" "$i" "$((N-1))" "$k" "$i"
done
done
echo "}"