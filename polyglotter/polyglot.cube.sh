#!/usr/bin/env bash
set -euo pipefail

N="${1:-4}"          # Grid size per face (4 = 16-cell nibble slice, 8 = 64-cell half-page)
BASE_OFFSET="${2:-0}" # Starting byte offset (e.g., 0 for C0+$IFS slice, 64 for 0x40..0x7F)

if (( N < 2 || N > 16 )); then
  echo "Usage: $0 <N: 2..16> [base_offset: 0..240]" >&2
  exit 1
fi

python3 - "$N" "$BASE_OFFSET" <<'PY'
import sys

N = int(sys.argv[1])
BASE = int(sys.argv[2])

# DEC NRCS German 12 Bowen-knot (⌘) overrides
NRCS_DE = {
    0x40: '§', 0x5B: 'Ä', 0x5C: 'Ö', 0x5D: 'Ü',
    0x7B: 'ä', 0x7C: 'ö', 0x7D: 'ü', 0x7E: 'ß'
}

# SI 960 7-bit Hebrew overrides (0x60..0x7A -> U+05D0..U+05EA)
SI_960 = {0x60 + i: chr(0x05D0 + i) for i in range(27)}

# Self-describing CP437 C0 control glyphs (0x00..0x1F) + explicit $IFS tags
CP437_C0_GLYPHS = (
    "␀☺☻♥♦♣♠•◘○◙♂♀♪♫☼"
    "►◄↕‼¶§▬↨↑↓→←∟↔▲▼"
)
IFS_TAGS = {0x09: "HT($IFS)", 0x0A: "LF($IFS)", 0x20: "SP($IFS)"}

def cp437_vis(b):
    if b < 0x20:
        return CP437_C0_GLYPHS[b]
    if b == 0x7F:
        return "⌂"
    return bytes([b]).decode("cp437")

def nrcs_vis(b):
    b7 = b & 0x7F
    if b7 in NRCS_DE:
        return NRCS_DE[b7] + "⌘"
    return cp437_vis(b7) if b7 >= 0x20 else f"C0:{b7:02X}"

def si960_vis(b):
    b7 = b & 0x7F
    if b7 in SI_960:
        return SI_960[b7]
    return cp437_vis(b7) if b7 >= 0x20 else f"C0:{b7:02X}"

def cp869_vis(b):
    # Map into upper 8-bit plane (0x80..0xFF) if b < 0x80 so Greek/Box glyphs show
    b8 = b | 0x80
    ch = bytes([b8]).decode("cp869", errors="replace")
    return ch if (ch.isprintable() and ch != "\ufffd") else f"C1:{b8:02X}"

def unicode_head(b):
    ch = cp437_vis(b)
    cp = ord(ch)
    ulen = len(ch.encode("utf-8"))
    return f"U+{cp:04X}\\n({ulen}B UTF8)"

def bmp_back(b):
    # Shows C0/C1 control plane vs BMP projection
    zone = "C0" if b < 0x20 else ("GL" if b < 0x80 else ("C1" if b < 0xA0 else "GR"))
    return f"0x{b:02X} [{zone}]\\n0b{b:08b}"

# Face layout: (FaceName, bx, by, BaseFillColor, LabelFn)
FACES = [
    ("U", 1, 0, "#F4F6F9", unicode_head), # Head: UNICODE scalar + UTF-8 ByteLength
    ("L", 0, 1, "#FFE4CC", si960_vis),    # Left: SI 960 (Hebrew control group)
    ("F", 1, 1, "#D8F3DC", cp437_vis),    # Front: CP437 (Self-describing C0 + $IFS)
    ("R", 2, 1, "#FAD2E1", nrcs_vis),     # Right: DEC NRCS / ISO 646 (⌘ deltas)
    ("B", 3, 1, "#D0E1F9", bmp_back),     # Back: Binary mask & C0/GL/C1/GR zone
    ("D", 1, 2, "#FFF3B0", cp869_vis),    # Bottom: CP869 (Greek + Box control group)
]

print("graph EncodingPolyglotCube {")
print("    layout=neato")
print("    dpi=72")  # Exact 72 pixel units per inch
print('    node [shape=box, style=filled, width=1.0, height=1.0, fixedsize=shape, fontsize=8, fontname="DejaVu Sans Mono"]')

for face, bx, by, default_color, fn in FACES:
    print(f"\n    // Face {face} ({N}x{N}) at block ({bx},{by})")
    for r in range(N):
        for c in range(N):
            idx = (BASE + r * N + c) & 0xFF
            x = bx * N + c
            y = -1 * (by * N + r)
            val = fn(idx).replace('"', '\\"')
            tag = f"\\n{IFS_TAGS[idx]}" if (face == "F" and idx in IFS_TAGS) else ""
            # Highlight $IFS cells on Front face and Bowen-knot (⌘) cells on Right face
            fill = default_color
            if face == "F" and idx in IFS_TAGS:
                fill = "#74C69D"
            elif face == "R" and "⌘" in val:
                fill = "#FF758F"

            label = f"{face}[0x{idx:02X}]\\n{val}{tag}"
            print(f'    "{face}_{r}_{c}" [label="{label}", fillcolor="{fill}", pos="{x},{y}!"]')

            if c + 1 < N:
                print(f'    "{face}_{r}_{c}" -- "{face}_{r}_{c+1}"')
            if r + 1 < N:
                print(f'    "{face}_{r}_{c}" -- "{face}_{r+1}_{c}"')

print("}")
PY
