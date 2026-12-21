#!/usr/bin/env bash
# controller_bridge.sh — Runs dali_prime_compass.sh, renders SVG/PNG, and dispatches state to UDP 3221
set -euo pipefail

N="${1:-3}"
PRIME_IDX="${2:-41}"
K_OFF="${3:-0}"
DIR_A="${4:-CW}"

# 1. Generate the Graphviz DOT graph from your controller
DOT_OUT="$(bash ./dali_prime_compass.sh "$N" "$PRIME_IDX" "$K_OFF" "$DIR_A")"
printf '%s\n' "$DOT_OUT" > "compass_N${N}_p${PRIME_IDX}.dot"

# Render SVG if graphviz (neato) is installed in Termux (pkg install graphviz)
# Note: The script assumes that dali_prime_compass.sh is in the same directory.
if command -v neato >/dev/null 2>&1; then
    neato -Tsvg "compass_N${N}_p${PRIME_IDX}.dot" -o "compass_N${N}_p${PRIME_IDX}.svg"
    echo "[OK] Rendered compass_N${N}_p${PRIME_IDX}.svg"
fi

# 2. Extract P_n and Field(n,k) from the controller's ISO_Legend node
P_VAL=$(printf '%s\n' "$DOT_OUT" | sed -n 's/.*P_[0-9]*=\([0-9]*\).*/\1/p')
F_VAL=$(printf '%s\n' "$DOT_OUT" | sed -n 's/.*Field k(nP)=\(-*[0-9]*\).*/\1/p')

# 3. Map DIR_A (CW | CCW | 180) to Chiral Header (0x81 vs 0x80) and (x, y) coordinates
python3 - "$P_VAL" "$F_VAL" "$DIR_A" << 'PY'
import socket, struct, sys

p_val = int(sys.argv[1]) & 0xFFFF
f_val = abs(int(sys.argv[2])) & 0xFFFF
dir_a = sys.argv[3]

if dir_a == "CW":
    # Left-handed (x < y) -> affine boundary 0x80 ready for CAS carry to 0x81
    x, y = min(p_val, f_val), max(p_val, f_val)
    if x == y: y += 1
    header64 = 0x0000168099999999
elif dir_a == "CCW":
    # Right-handed canonical (x >= y) -> projective nonce 0x81 locked
    x, y = max(p_val, f_val), min(p_val, f_val)
    header64 = 0x0000168100000000
else:  # "180" -> Diagonal achiral fixed locus (x == y, Q(x,x) = 4679*x^2)
    x = y = p_val
    header64 = 0x0000168100000000

pkt = struct.pack("!QHHQIHH", header64, x, y, 0, 0, 0, 0)
sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
sock.sendto(pkt, ("127.0.0.1", 3221))
print(f"[TX -> UDP 3221] DIR={dir_a} | P_n={p_val} Field={f_val} -> (x={x}, y={y}) | Header=0x{header64:016x}")
PY
