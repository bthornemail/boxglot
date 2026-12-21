#!/usr/bin/env bash
set -euo pipefail

# emmc_5line_refract.sh — 4 Parallel 10000168100000000n eMMC Lines + 5th SVG Node Supervisor
# Models N = 1..64 Dali-Cross Refraction on Q(x,y) = 23x^2 + 4567xy + 89y^2
#
# Usage:
#   ./emmc_5line_refract.sh [N:1..64] [step:0..9999] | neato -n2 -Tsvg -o refract_64.svg

N="${1:-8}"         # Grid dimension 1..64 (8 -> 64 cells/face; 64 -> 4096 cells/face)
STEP="${2:-0}"      # Orbit offset 0..9999

if (( N < 1 || N > 64 )); then
  echo "Error: N must be in 1..64 (got $N)" >&2
  exit 1
fi

# 4 Parallel 10000168100000000n eMMC Lines + 5th SVG Node Supervisor (BQF 23x^2 + 4567xy + 89y^2)
python3 - "$N" "$STEP" << 'PY'
import sys

N = int(sys.argv[1])
STEP = int(sys.argv[2])

BASE_17 = 10000168100000000
FWD_8   = 23456789
COMP_8  = 99999999 - FWD_8  # 76543210 (exact 9's complement dual)

# 4 parallel eMMC lines
line_secure = BASE_17 + (STEP % 23)
line_swap   = BASE_17 + ((STEP * 41) % 4567)
line_data1  = BASE_17 + FWD_8 + STEP
line_data2  = BASE_17 + COMP_8 - STEP

# 5th Line: BQF Refraction Supervisor Q(x,y) = 23x^2 + 4567xy + 89y^2
def bqf(x, y):
    return 23 * x * x + 4567 * x * y + 89 * y * y

# Tile size scales inversely with N so N=1..64 fits cleanly on a single canvas
tile = round(max(0.08, 2.4 / N), 4)
fs   = round(max(1.8, tile * 8.5), 2)

print('graph EMMC_5Line_Refraction {')
print('    layout=neato')
print('    dpi=72')
print('    splines=false')
print('    overlap=true')
print(f'    node [shape=box, style=filled, width={tile}, height={tile}, margin="0,0", fixedsize=shape, fontsize={fs}, fontname="DejaVu Sans Mono"]')

# 5th Supervisor Node governing the 4 parallel lines
sup_label = (
    f"5TH SUPERVISOR: Q(x,y)=23x²+4567xy+89y² (Diag=4679x²) | N={N} ({N*N} cells/face)\\n"
    f"L1[secure]={line_secure} | L2[swap]={line_swap}\\n"
    f"L3[data1]={line_data1} | L4[data2]={line_data2} (sum_tail={FWD_8+COMP_8})"
)
top_y = round((N * 2.2) * tile + 0.9, 3)
print(f'    "SVG_Supervisor_5" [shape=note, width=7.8, height=0.85, fontsize=8, fillcolor="#FFFBE6", pos="0,{top_y}!"]')
print(f'    "SVG_Supervisor_5" [label="{sup_label}"]')

# 6 Dali-Cross faces: Uu(1,0), Ll(0,1), Ff(1,1), Rr(2,1), Bb(3,1), Dd(1,2)
faces = [
    ("Uu", "secure", 1, 0, "#FFFFFF", "black"),
    ("Ll", "data1",  0, 1, "#FF5800", "black"),
    ("Ff", "bqf",    1, 1, "#009B48", "white"),
    ("Rr", "data2",  2, 1, "#B71234", "white"),
    ("Bb", "swap",   3, 1, "#0046AD", "white"),
    ("Dd", "comp",   1, 2, "#FFD500", "black"),
]

for fname, lane, bx, by, fill, fg in faces:
    for r in range(N):
        for c in range(N):
            px = round(((bx * N + c) - (2.0 * N - 0.5)) * tile, 4)
            py = round(((1.5 * N - 0.5) - (by * N + r)) * tile, 4)
            q_val = bqf((c + STEP) % 41, (r + STEP) % 41)
            q_mod = q_val % 4679  # Refracted modulo diagonal prime 4679
            nid = f"{fname}_{r}_{c}"
            lbl = f"{q_mod:04d}" if N <= 16 else f"{q_mod % 100:02d}"
            print(f'    "{nid}" [id="svg_{nid}", label="{lbl}", fillcolor="{fill}", fontcolor="{fg}", pos="{px},{py}!"]')

print('}')
PY
