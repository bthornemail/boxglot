#!/usr/bin/env bash
# ===========================================================================
# build/lib/base.sh -- SHARED BASE ALGORITHMS for the three projects
#
#   BoardGame          -> build/boardgame.sh
#   CharacterSetPolyglot -> build/charset.sh
#   StoryBoard         -> build/storyboard.sh
#
# Source this from each project:  source "$(dirname "$0")/lib/base.sh"
# It enables strict mode for the caller and defines no side-effecting output.
#
# Shared pieces:
#   * six-factor strict meter: MIN MAX LOW HIGH OPTIMAL CURRENT(value)
#     METER_VAL (wire token "IFS=") = (MIN*LOW) + (MAX*HIGH)/(CURRENT*OPTIMAL)
#     Zero-basis: MIN=0 zeroes the first term; OPTIMAL is clamped >= 1.
#   * code-point boundary constraints 0x00..0xFFFFFFFF, cube extent 2..15
#   * coordinate algebra COL_i/ROW_i/INDEX_f, zone, UTF-8 length
#   * radix registers: deg60 cycle, 6-bit mask 0x3F (orbit 21, gcd(60,63)=3),
#     7-bit mask 0x7F (orbit 127, gcd(60,127)=1), digital root, 2x8x4 routing
#   * ISO A_i/B_i/C_i page geometry + 72-unit DOT cube-net emitters
#   * Unicode block rows and charset rows, bridged by \037-delimited records
# ===========================================================================
set -euo pipefail

# --- constants -------------------------------------------------------------
readonly BASE_UPT=72
readonly UPT="$BASE_UPT"                  # points per inch (pin-coordinate unit)
readonly CODE_MIN=$((0x00000000))
readonly CODE_MAX=$((0xFFFFFFFF))
readonly BITS_A=7 BITS_B=8 BITS_C=16
readonly PAGES_A=1 PAGES_B=2 PAGES_C=4   # B_i = 2 A-pages, C_i = 4 A-pages
readonly US=$'\037'                       # Unit Separator: non-whitespace IFS
# Masks, not moduli: & 0x3F keeps 6 bits (gcd(60,63)=3 -> 21-step orbit),
# & 0x7F keeps 7 bits (gcd(60,127)=1 -> full 127-step orbit). The 60-step
# angular cycle (deg60) is a separate index, stepped independently.
readonly MASK6=$((0x3F)) MASK7=$((0x7F)) FRAME_MOD=60
GRID_SCALE="${GRID_SCALE:-2}"             # cell pitch multiplier; override via env
BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=dec_tables.sh
source "$BASE_DIR/dec_tables.sh"           # generated luit tables, quoted here-docs

# --- 1. Six-factor meter + strict boundary/constraint modals ----------------
MIN="${MIN:-$((2#0000))}"          # binary zero basis
MAX="${MAX:-$((16#0000007F))}"     # 7-bit ceiling
LOW="${LOW:-$((0x10980))}"         # Meroitic Hieroglyphs base
HIGH="${HIGH:-$((0x109A0))}"       # Meroitic Cursive base
OPTIMAL="${OPTIMAL:-$((8#000001))}" # octal unit step (nonzero guard)
CURRENT="${CURRENT:-1}"            # active step / $1..$9 nibble reader
METER_FROM_ENV="${METER_FROM_ENV:-0}"
METER_VAL=0

constrain() {            # strict modal: clamp v into [lo,hi]
  local v="$1" lo="$2" hi="$3"
  (( v < lo )) && v=$lo
  (( v > hi )) && v=$hi
  printf '%d' "$v"
}
code_guard() { constrain "$1" "$CODE_MIN" "$CODE_MAX"; }
cube_guard() { constrain "$1" 2 15; }

meter_eval() {           # METER_VAL (wire "IFS=") = (MIN*LOW)+(MAX*HIGH)/(CURRENT*OPTIMAL)
  local denom=$(( CURRENT * OPTIMAL ))
  (( denom == 0 )) && denom=1               # keep OPTIMAL >= 1: no divide by zero
  METER_VAL=$(( (MIN * LOW) + (MAX * HIGH) / denom ))
  METER_VAL="$(code_guard "$METER_VAL")"   # clamp to [0x00, 0xFFFFFFFF]
}
meter_config() {         # meter_config min max low high optimal current
  [[ $# -eq 6 ]] || { echo "meter_config needs 6 factors" >&2; return 1; }
  MIN="$1"; MAX="$2"; LOW="$3"; HIGH="$4"; OPTIMAL="$5"; CURRENT="$6"
  meter_eval
}
meter_apply() {          # target defaults, but an injected mêtron wins
  if [[ "$METER_FROM_ENV" == 1 ]]; then meter_eval; else meter_config "$@"; fi
}
meter_report() {         # human-readable radix view of the six factors
  printf 'meter: MIN=%d (0b0) MAX=0x%02X LOW=U+%04X HIGH=U+%04X OPT=0o%o CUR=%d IFS=%d\n' \
    "$MIN" "$MAX" "$LOW" "$HIGH" "$OPTIMAL" "$CURRENT" "$METER_VAL" >&2
}

# --- 1b. ISO 2022 ranked designation lattice (degree = max active order) ----
# A character set is NOT an arithmetic sum here. Each positional term $1..$N
# designates one ISO 2022 slot; the expression's degree is the highest active
# designation order. The six-factor mêtron is evaluated only when the stream
# is probed, so "congregation" means the codepoints present at that instant.
declare -a DEC_TERMS=(B K 0 '%5' '"4' '>')
declare -a DEC_ESC=(   '(B'   '(K'   '(0'   ')%5'   ')"4'   '(>')
declare -a DEC_BANK=(  G0     G0     G0     G1      G1     G0)
declare -a DEC_ROLE=(  ZERO   NRCS   STRUCT LOW     HIGH   OPTIMAL)
readonly DEC_RE='^min=[0-9]+ max=[0-9]+ low=[0-9]+ high=[0-9]+ current=[0-5] optimal=[0-9]+ degree=[0-5] cps=.*$'

dec_term_order() {       # designation token -> order 0..5, or -1
  local term="$1" i
  for ((i = 0; i < ${#DEC_TERMS[@]}; i++)); do
    if [[ "$term" == "${DEC_TERMS[$i]}" ]]; then printf '%d' "$i"; return; fi
  done
  printf '%d' -1
}

dec_degree() {           # degree = max(order of terms), never a sum
  local deg=0 o term
  for term in "$@"; do
    o="$(dec_term_order "$term")"
    (( o > deg )) && deg=$o
  done
  printf '%d' "$deg"
}

dec_stream_bytes() {     # designations + payload hex -> full ISO 2022 hex
  python3 - "$1" "$2" <<'PY'
import sys
terms = sys.argv[1].split()
payload = bytes.fromhex(sys.argv[2])
des = {
    'B': (b'(B', False), 'K': (b'(K', False), '0': (b'(0', False),
    '%5': (b')%5', True), '"4': (b')"4', True), '>': (b'(>', False),
}
out = bytearray()
active_g1 = False
for term in terms:
    if term not in des:
        sys.exit(f'unknown DEC designation: {term}')
    seq, is_g1 = des[term]
    out += b'\x1b' + seq
    active_g1 = is_g1                       # last designation wins per bank
if active_g1:
    out.append(0x0E)                       # SO: GL <- G1 (GR active)
out += payload
if active_g1:
    out.append(0x0F)                       # SI: GL <- G0
sys.stdout.write(out.hex())
PY
}

dec_probe_bytes() {      # ISO 2022 hex -> UTF-8 via luit on a pty
  local hex="$1" locale="${2:-ISO8859-1}" cmd
  command -v luit   >/dev/null || { echo 'luit is required' >&2; return 1; }
  command -v script >/dev/null || { echo 'script is required' >&2; return 1; }
  printf -v cmd 'luit -encoding %q python3 -c %q %q' "$locale" \
    'import sys,binascii;sys.stdout.buffer.write(binascii.unhexlify(sys.argv[1]))' "$hex"
  script -qec "$cmd" /dev/null 2>/dev/null | tr -d '\r'
}

dec_congregation() {     # UTF-8 text + degree -> \037 record
  python3 - "$1" "$2" <<'PY'
import sys
degree = int(sys.argv[1])
cps = [ord(c) for c in sys.argv[2] if c not in '\r\n']
lo = [c for c in cps if c <= 0x7F]
hi = [c for c in cps if c > 0x7F]
# OPTIMAL is the order-5 DEC Technical contribution; nonzero guard otherwise.
optimal = sum(1 for c in cps if 0x2300 <= c <= 0x23FF) or 1
fields = [
    str(min(cps) if cps else 0),
    str(max(cps) if cps else 0),
    str(min(lo) if lo else 0),
    str(max(hi) if hi else 0),
    str(degree),
    str(optimal),
    ','.join(f'{c:04X}' for c in cps),
]
print('\037'.join(fields))
PY
}

dec_eval() {             # dec_eval "B 0 %5" "6c7177716b" [locale]
  local terms="$1" payload="$2" locale="${3:-ISO8859-1}"
  local -a tokens=()
  read -r -a tokens <<< "$terms"
  DEC_DEGREE="$(dec_degree "${tokens[@]}")"
  DEC_STREAM="$(dec_stream_bytes "$terms" "$payload")"
  DEC_UTF8="$(dec_probe_bytes "$DEC_STREAM" "$locale")"
  local rec
  rec="$(dec_congregation "$DEC_DEGREE" "$DEC_UTF8")"
  IFS="$US" read -r DEC_MIN DEC_MAX DEC_LOW DEC_HIGH DEC_CURRENT DEC_OPTIMAL DEC_CPS <<< "$rec"
  DEC_RECORD="min=$DEC_MIN max=$DEC_MAX low=$DEC_LOW high=$DEC_HIGH current=$DEC_CURRENT optimal=$DEC_OPTIMAL degree=$DEC_DEGREE cps=$DEC_CPS"
  if [[ "$DEC_RECORD" =~ $DEC_RE ]]; then DEC_MATCH=1; else DEC_MATCH=0; fi
}

# --- 2. Coordinate algebra --------------------------------------------------
coords() {               # byte -> COL_i ROW_i INDEX_f
  local b=$(( $1 & 0xFF ))
  COL_i=$(( b >> 4 )); ROW_i=$(( b & 0x0F )); INDEX_f=$b
}
zone_of() {              # byte -> ZONE
  local b=$(( $1 & 0xFF ))
  if   (( b <= 0x1F )); then ZONE=C0
  elif (( b <= 0x7F )); then ZONE=GL
  elif (( b <= 0x9F )); then ZONE=C1
  else ZONE=GR
  fi
}
utf8_len() {             # scalar -> ULEN
  local cp="$1"
  if   (( cp <= 0x7F   )); then ULEN=1
  elif (( cp <= 0x7FF  )); then ULEN=2
  elif (( cp <= 0xFFFF )); then ULEN=3
  else ULEN=4
  fi
}
hex2() { printf -v HEX2 '%02X' "$(( $1 & 0xFF ))"; }
hex4() { printf -v HEX4 '%04X' "$(( $1 & 0xFFFF ))"; }
hex8() { printf -v HEX8 '%08X' "$(( $1 & 0xFFFFFFFF ))"; }
glyph_of() {             # scalar -> GLYPH (guarded to Unicode domain)
  local cp=$(( $1 & 0x10FFFF ))
  printf -v GLYPH "\\U$(printf '%08x' "$cp")"
}
fmt_half() {             # doubled integer -> HF ("x.0" / "x.5")
  local v="$1"
  if   (( v % 2 == 0 )); then HF="$(( v / 2 )).0"
  elif (( v < 0 ));      then HF="-$(( (-v) / 2 )).5"
  else                        HF="$(( v / 2 )).5"
  fi
}
esc_var() {              # DOT-safe string -> ESCAPED (no subshell)
  ESCAPED="$1"
  ESCAPED="${ESCAPED//\\/\\\\}"
  ESCAPED="${ESCAPED//\"/\\\"}"
}

# --- 3. Radix register machine: 2 stacks x 8 rows x 4 chars ----------------
deg60()       { DEG60=$(( $1 % 60 )); }
digital_root() { local n=$1; DROOT=$(( n == 0 ? 0 : 1 + (n - 1) % 9 )); }
xor127()      { XOR127=$(( ($1 & 0x7F) ^ 0x7F )); }
nxor63()      { NXOR63=$(( ~($1 ^ 0x3F) & 0x7F )); }
stack_route() {          # byte -> STACK SLOT ROW REG
  local o=$(( $1 & 0x7F ))
  STACK=LOW; SLOT=$(( o + 1 ))
  if   (( o >= 64 )); then STACK=HIGH; SLOT=$(( 65 + (o - 64) % 96 ))
  elif (( o >= 32 )); then SLOT=$(( 33 + o - 32 ))
  fi
  ROW=$(( (o & 31) / 4 )); REG=$(( (o & 31) % 4 ))
}

# --- 4. ISO page geometry (here-string presets) ----------------------------
iso_preset() {           # iso_preset N -> ISO_I CW CH BW BH AW AH + anchors
  local n="$1" iso
  if   (( n <= 3  )); then iso="4:16.5:11.7:15.2:10.7:13.9:9.8"
  elif (( n <= 5  )); then iso="3:25.5:18.0:23.4:16.5:21.5:15.2"
  elif (( n <= 8  )); then iso="2:39.4:27.8:36.1:25.5:33.1:23.4"
  elif (( n <= 11 )); then iso="1:55.7:39.4:51.1:36.1:46.8:33.1"
  else                     iso="0:78.8:55.7:72.2:51.1:66.2:46.8"
  fi
  IFS=: read -r ISO_I CW CH BW BH AW AH <<< "$iso"
  # Scale the whole ISO frame with the cell pitch so the net never collides
  # with the compass frame or the legend.
  read -r CW CH BW BH AW AH <<< "$(awk -v a="$CW" -v b="$CH" -v c="$BW" -v d="$BH" \
    -v e="$AW" -v f="$AH" -v s="$GRID_SCALE" 'BEGIN {
      printf "%.2f %.2f %.2f %.2f %.2f %.2f\n", a*s, b*s, c*s, d*s, e*s, f*s
    }')"
  read -r NEG_HX POS_HX IN_NEG_X IN_POS_X NEG_HY POS_HY IN_NEG_Y IN_POS_Y LEGEND_Y <<< "$(
    awk -v cw="$CW" -v ch="$CH" -v aw="$AW" -v ah="$AH" -v u="$UPT" 'BEGIN {
      hx = (cw/2 - 0.55) * u; hy = (ch/2 - 0.55) * u;
      ix = (aw/2 - 0.45) * u; iy = (ah/2 - 0.45) * u;
      printf "%.2f %.2f %.2f %.2f %.2f %.2f %.2f %.2f %.2f\n", \
             -hx, hx, -ix, ix, -hy, hy, -iy, iy, hy
    }'
  )"
}

# --- 5. Shared DOT emitters -------------------------------------------------
dot_open() {             # dot_open GraphName
  cat <<EOF
graph $1 {
    layout=neato
    charset="UTF-8"
    dpi=$BASE_UPT
EOF
}
dot_close() { cat <<'DOTFOOT'
}
DOTFOOT
}
dot_legend() {           # dot_legend "label text"
  cat <<EOF
    size="$(awk -v c="$CW" -v h="$CH" 'BEGIN { printf "%.2f,%.2f", c+2, h+2 }')"
    page="${CW},${CH}"
    splines=false
    node [shape=box, style=filled, width=${GRID_SCALE}.0, height=${GRID_SCALE}.0, fixedsize=shape, fontsize=8, fontname="DejaVu Sans Mono"]
    "MODEL_Legend" [shape=note, width=12.0, height=2.2, fillcolor="#FFFBE6", pos="0,${LEGEND_Y}!", URL="#legend", tooltip="meter ${MIN} ${MAX} ${LOW} ${HIGH} ${CURRENT} ${OPTIMAL} IFS=${METER_VAL}", label="$1"]
EOF
}
dot_compass() {
  local id x1 y1 p1 x2 y2 p2 title
  while IFS=: read -r id x1 y1 p1 x2 y2 p2 title; do
    cat <<EOF
    "${id}_1" [shape=circle, width=0.55, label="${title}\\nCW", fillcolor="#F4F4F4", pos="${x1},${y1}!"]
    "${id}_2" [shape=circle, width=0.55, label="${title}\\nCCW", fillcolor="#DCDCDC", pos="${x2},${y2}!"]
    "${id}_1":${p1} -- "${id}_2":${p2} [penwidth=2.2, color="#222222"]
EOF
  done <<EOF
NW:${NEG_HX}:${POS_HY}:se:${IN_NEG_X}:${IN_POS_Y}:nw:NW
NE:${IN_POS_X}:${IN_POS_Y}:ne:${POS_HX}:${POS_HY}:sw:NE
SW:${NEG_HX}:${NEG_HY}:ne:${IN_NEG_X}:${IN_NEG_Y}:sw:SW
SE:${IN_POS_X}:${IN_NEG_Y}:se:${POS_HX}:${NEG_HY}:nw:SE
EOF
}
dot_frame() { cat <<'DOTFRAME'
    "NW_1":e -- "NE_2":w [style=dashed, color="#888888", label="C_i North / Head"]
    "NE_2":s -- "SE_2":n [style=dashed, color="#888888", label="C_i East"]
    "SE_2":w -- "SW_1":e [style=dashed, color="#888888", label="C_i South / Tail"]
    "SW_1":n -- "NW_1":s [style=dashed, color="#888888", label="C_i West"]
DOTFRAME
}
cube_specs() {           # default unfolded net -> global CUBE_SPECS array
  CUBE_SPECS=(
    "Uu:U:1:0:#FFFFFF:black"
    "Ll:L:0:1:#FF5800:black"
    "Ff:F:1:1:#009B48:white"
    "Rr:R:2:1:#B71234:white"
    "Bb:B:3:1:#0046AD:white"
    "Dd:D:1:2:#FFD500:black"
  )
}
emit_cube_grid() {       # emit_cube_grid N BASE callback [specs...]
  local n="$1" base="$2" cb="$3"; shift 3
  local specs=()
  if (( $# == 0 )); then cube_specs; specs=("${CUBE_SPECS[@]}"); else specs=("$@"); fi
  local off_x2=$(( 4 * n - 1 )) off_y2=$(( 3 * n - 1 ))
  local spec flabel face bx by fill fg r c x2 y2 xstr ystr cp b hx
  for spec in "${specs[@]}"; do
    IFS=: read -r flabel face bx by fill fg <<< "$spec"
    printf '\n    // Face %s (%dx%d) block(%s,%s)\n' "$flabel" "$n" "$n" "$bx" "$by"
    for ((r = 0; r < n; r++)); do
      for ((c = 0; c < n; c++)); do
        # pos is in points (72/inch) so cmap/imap rects match node sizes 1:1
        x2=$(( (2 * (bx * n + c) - off_x2) * GRID_SCALE * UPT ))
        y2=$(( (off_y2 - 2 * (by * n + r)) * GRID_SCALE * UPT ))
        fmt_half "$x2"; xstr="$HF"; fmt_half "$y2"; ystr="$HF"
        b=$(( (base + r * n + c) & 0xFF ))
        cp=$(( base + r * n + c ))
        PAYLOAD=""; FILL2="$fill"
        "$cb" "$face" "$cp" "$b"
        printf -v hx '%02X' "$b"
        printf '    "%s_%d_%d" [label="%s%d,%d%s", fillcolor="%s", URL="#%s_%d_%d", tooltip="%s U+%s idx=%d", pos="%s,%s!"]\n' \
          "$face" "$r" "$c" "$flabel" "$r" "$c" "$PAYLOAD" "$FILL2" \
          "$face" "$r" "$c" "$face" "$hx" "$cp" "$xstr" "$ystr"
        if (( c + 1 < n )); then
          printf '    "%s_%d_%d":e -- "%s_%d_%d":w\n' "$face" "$r" "$c" "$face" "$r" "$((c+1))"
        fi
        if (( r + 1 < n )); then
          printf '    "%s_%d_%d":s -- "%s_%d_%d":n\n' "$face" "$r" "$c" "$face" "$((r+1))" "$c"
        fi
      done
    done
  done
}
emit_seams() {           # emit_seams N
  local n="$1" i
  cat <<'DOTSEAMS'

    // Inter-face folding seams
DOTSEAMS
  for ((i = 0; i < n; i++)); do
    printf '    "U_%d_%d":s -- "F_0_%d":n [style=dashed, color="#555555"]\n' "$((n-1))" "$i" "$i"
    printf '    "F_%d_%d":s -- "D_0_%d":n [style=dashed, color="#555555"]\n' "$((n-1))" "$i" "$i"
    printf '    "L_%d_%d":e -- "F_%d_0":w [style=dashed, color="#555555"]\n' "$i" "$((n-1))" "$i"
    printf '    "F_%d_%d":e -- "R_%d_0":w [style=dashed, color="#555555"]\n' "$i" "$((n-1))" "$i"
    printf '    "R_%d_%d":e -- "B_%d_0":w [style=dashed, color="#555555"]\n' "$i" "$((n-1))" "$i"
  done
}

# --- 6. Unicode block rows (Python here-doc -> \037 records) ---------------
# fields: cp dec | hex4 | hex8 | glyph(escaped) | utf8len | name | glyph(raw)
unicode_rows() {         # unicode_rows START END
  PYTHONIOENCODING=utf-8 python3 - "$1" "$2" <<'PY'
import sys, unicodedata
lo, hi = int(sys.argv[1]), int(sys.argv[2])
def d(s):
    return s.replace('\\', '\\\\').replace('"', '\\"').replace('\037', ' ').replace('\n', ' ')
for cp in range(lo, min(hi, 0x10FFFF) + 1):
    ch = chr(cp)
    name = unicodedata.name(ch, 'UNASSIGNED') if ch.isprintable() else 'CONTROL'
    ulen = 1 if cp <= 0x7F else 2 if cp <= 0x7FF else 3 if cp <= 0xFFFF else 4
    print('\037'.join([str(cp), f"{cp:04X}", f"{cp:08x}", d(ch), str(ulen), d(name), ch]))
PY
}

# --- 7. Charset rows (all CharacterSetPolyglot planes) ---------------------
# fields: b hex zone ascii nrcs mcs si960 hebrew8 cp437 cp869 cp862
#         u437 ulen437 unrcs ulenNrcs u4 ulen4 u862 ulen862 knot delta ifs
charset_rows() {         # charset_rows BASE COUNT
  PYTHONIOENCODING=utf-8 python3 - "$1" "$2" <(dec_hebrew_rows) <<'PY'
import sys
base, count = int(sys.argv[1]), int(sys.argv[2])

# Exact DEC Hebrew 8-bit table generated by test/dec_diff.sh from luit.
dec_hebrew = {}
for line in open(sys.argv[3], encoding='utf-8'):
    parts = line.split(maxsplit=2)
    if len(parts) >= 2:
        dec_hebrew[int(parts[0], 16)] = int(parts[1], 16)

NRCS_DE = {0x40:'§',0x5B:'Ä',0x5C:'Ö',0x5D:'Ü',0x7B:'ä',0x7C:'ö',0x7D:'ü',0x7E:'ß'}
MCS     = {0x23:'£',0x40:'§',0x5B:'É',0x5C:'Ø',0x5D:'Å',0x60:'à',0x7B:'é',0x7C:'ø',0x7D:'å',0x7E:'¨'}
KNOT    = {0x23,0x24,0x40,0x5B,0x5C,0x5D,0x5E,0x60,0x7B,0x7C,0x7D,0x7E}
SI960   = {0x60 + i: chr(0x05D0 + i) for i in range(27)}
IFS     = {0x09:'HT',0x0A:'LF',0x0D:'CR',0x20:'SP'}
CP437_C0 = "␀☺☻♥♦♣♠•◘○◙♂♀♪♫☼►◄↕‼¶§▬↨↑↓→←∟↔▲▼"

def d(s):
    return s.replace('\\', '\\\\').replace('"', '\\"').replace('\037', ' ').replace('\n', ' ')

def dec(code, b):
    ch = bytes([b]).decode(code, errors='replace')
    return ch if ch.isprintable() and ch != '\ufffd' else '·'

def g437(b):
    if b < 0x20: return CP437_C0[b]
    if b == 0x7F: return '⌂'
    return dec('cp437', b)

def zone(b):
    return 'C0' if b <= 0x1F else 'GL' if b <= 0x7F else 'C1' if b <= 0x9F else 'GR'

def ulen(cp):
    return 1 if cp <= 0x7F else 2 if cp <= 0x7FF else 3 if cp <= 0xFFFF else 4

for k in range(count):
    b = (base + k) & 0xFF
    b7 = b & 0x7F
    a0 = chr(b7) if 0x20 <= b7 <= 0x7E else '·'
    a1 = NRCS_DE.get(b7, a0)
    a2 = MCS.get(b7, a0)
    a3 = SI960.get(b7, a0)
    # Exact DEC Hebrew 8-bit (0xE0..0xFA ALEF..TAW, 0xFD/0xFE LRM/RLM).
    a4 = chr(dec_hebrew[b]) if b in dec_hebrew else (a0 if a0 != '·' else '·')
    a5 = g437(b)
    a6 = dec('cp869', b)
    a7 = dec('cp862', b)
    rec = [str(b), f"{b:02X}", zone(b),
           d(a0), d(a1), d(a2), d(a3), d(a4), d(a5), d(a6), d(a7),
           f"{ord(a5):04X}", str(ulen(ord(a5))),
           f"{ord(a1):04X}", str(ulen(ord(a1))),
           f"{ord(a4):04X}", str(ulen(ord(a4))),
           f"{ord(a7):04X}", str(ulen(ord(a7))),
           "1" if b7 in KNOT else "0",
           "1" if b7 in NRCS_DE else "0",
           IFS.get(b, '-')]
    print('\037'.join(rec))
PY
}
