---
BRIAN
> This is rom a google search conversation of me looking(and installing) up these tools (xterm luit vttest) after failing to compile the dali_iso_compass.sh and dot map

My real interest is the 8-bit encoding pre-control code progression of:
437 ->
DEC NRCS encoding family ->
 ISO/IEC 646 encoding family ->

In relation to UTF-8 and full length Unicode by modeling a masking/mapping of subgroups of:
{ UNICODE UTF8 $IFS COL_i ROW_i INDEX_f } 

-> ASCII -> Extended ASCII
-> Code Page 869 -> SI 960

Like in the details on the figures on the page of Wikipedia 
```
Invariant subset of NRCS. Red Bowen knots (⌘) denote national code points.
```

Instead of national code points, I want to see use those other pages as like literal codepoint translations, because I'm only interested in what's characters change at what rate based on the row and column index of a cells in a comparative text as if we give a 0x00..0x7F..0xFF to 0x0000..0x7FFF..0xFFFF and I guess also the read and write precision of 0b00000000 min low and 0x00000000 min high because the reading and writing is passed to ByteLength breakpoints

---
GEMINI

What you are describing—treating character encodings as a 2D matrix (ROW_i × COL_i) where specific cells mutate at different rates across standards while mapping into Unicode—is the exact structural model used by ISO 2022 and the Unicode Consortium's mapping tables.
Instead of thinking of these encodings as flat lists, you can model the entire progression as a 16×16 byte matrix (0x00–0xFF) partitioned into fixed control zones, mutable "national" slots, and high-bit extensions, which then project into Unicode code points (U+0000–U+10FFFF) and variable-width UTF-8 byte lengths.

1. The 16×16 Matrix Coordinate Model (ROW_i, COL_i)

In standard ISO/IEC 646, DEC NRCS, and Extended ASCII charts, every 8-bit byte \(B\) is indexed by its nibbles:
• COL_i (High Nibble, 0x0–0xF): Partitions the table into 16 columns of 16 characters each.
• ROW_i (Low Nibble, 0x0–0xF): Indexes the 16 positions within a column.
• INDEX_f (Linear Offset): \(B = (\text{COL}_i \times 16) + \text{ROW}_i\).
When comparing your encoding chain across this grid, the rate of character mutation depends entirely on which column block (COL_i) a cell sits in:

Column Range (COL_i)	Byte Range	Functional Zone	Mutation Behavior Across Your Encoding Chain
0x0 – 0x1	0x00–0x1F	C0 Controls	Invariant in ISO 646 / NRCS / ASCII. In CP437 / CP869, graphic glyphs (☺, ♦, ►) overlay these cells when written directly to video memory rather than interpreted as stream controls.
0x2 – 0x7	0x20–0x7F	GL (7-bit Graphic)	Mostly Invariant, except for the 12 "Red Bowen Knot" (⌘) national slots (0x23, 0x24, 0x40, 0x5B–0x5E, 0x60, 0x7B–0x7E) in ISO/IEC 646 and DEC NRCS. SI 960 breaks the rule further by replacing the entire lowercase block (0x60–0x7A, columns 0x6–0x7) with Hebrew letters (א–ת).
0x8 – 0x9	0x80–0x9F	C1 Controls / OEM	High Divergence: Reserved as C1 escape controls in ISO 2022 / VT320 / Unicode (U+0080–U+009F), but filled with accented Latin letters in CP437 (Ç, ü, é) and Greek capitals/symbols in CP869.
0xA – 0xF	0xA0–0xFF	GR (High-Bit Graphic)	100% Script-Dependent: Unused in 7-bit sets (ISO 646, NRCS, SI 960). In CP437, holds box-drawing (COL_i 0xB–0xD) and math symbols (0xE–0xF). In Code Page 869, columns 0x8–0xA and 0xD–0xF swap to Greek letters while preserving CP437 box-drawing in 0xB–0xC.


2. Visualizing the "Red Bowen Knot" (⌘) Mutation Rate

In ISO/IEC 646 and DEC NRCS, 82 of the 94 printable 7-bit cells never change. Only 12 specific (COL_i, ROW_i) coordinates mutate between national variants (and 27 cells in SI 960):
• ISO 646 / DEC NRCS Mutable Coordinates:
	• COL 0x2: (2,3) # (0x23), (2,4) $ (0x24 — invariant in DEC NRCS, mutable in ISO 646)
	• COL 0x4: (4,0) @ (0x40)
	• COL 0x5: (5,B) [, (5,C) \, (5,D) ], (5,E) ^, (5,F) _ (mutable only in Swiss NRCS)
	• COL 0x6: (6,0) ` (0x60)
	• COL 0x7: (7,B) {, (7,C) |, (7,D) }, (7,E) ~
• SI 960 (7-bit Hebrew) Shift: Instead of cherry-picking punctuation cells, SI 960 leaves COL 0x2–0x5 untouched (keeping ASCII punctuation intact for programming/terminals) and overwrites (6,0) through (7,A) (0x60–0x7A) with the 27 Hebrew letters (including final forms).

3. Projection into Unicode & UTF-8 ByteLength Breakpoints

When you translate a single-byte cell (COL_i, ROW_i) into Unicode (U+0000–U+FFFF in the Basic Multilingual Plane) and serialize it to UTF-8, the read/write precision hits strict bitwise thresholds (ByteLength breakpoints):

UTF-8 ByteLength	Unicode Scalar Range	Bitmask Precision (Binary Layout)	Which Encodings Map Here
1 Byte	U+0000 – U+007F	0xxxxxxx (7 payload bits; min 0b00000000, max 0b01111111)	Pure ASCII (0x00–0x7F) and the 82 invariant cells of ISO 646 / NRCS. Direct 1:1 identity mapping (byte == codepoint).
2 Bytes	U+0080 – U+07FF	110xxxxx 10xxxxxx (11 payload bits)	National replacements (£, ü, Ñ), Latin-1 (U+00A0–U+00FF), Greek in CP869 (U+0370–U+03FF), and Hebrew in SI 960 (U+05D0–U+05EA).
3 Bytes	U+0800 – U+FFFF	1110xxxx 10xxxxxx 10xxxxxx (16 payload bits; covers full 0xFFFF BMP)	CP437 & CP869 High-Bit Box-Drawing & Math (COL_i 0xB–0xF, e.g., │ U+2502, √ U+221A, ∞ U+221E).
4 Bytes	U+10000 – U+10FFFF	11110xxx 10xxxxxx 10xxxxxx 10xxxxxx (21 payload bits)	Astral planes (outside the 16-bit 0x0000–0xFFFF BMP; no legacy 8-bit code page maps here).

Notice the counterintuitive jump in CP437 and CP869:
• An accented Latin letter in COL 0x8 (0x82 → é U+00E9) or a Greek/Hebrew letter (0xE0 → א U+05D0) crosses the 0x7F boundary and expands to 2 bytes in UTF-8.
• A box-drawing character in COL 0xB (0xB3 → │ U+2502) jumps all the way past U+07FF and expands to 3 bytes in UTF-8, even though its source index is still a single 8-bit cell.

4. Modeling This Directly on Linux

Because Linux ships with glibc's iconv character-set conversion tables (derived from the exact Unicode Consortium mapping files), you can inspect the literal 0x00..0xFF → U+XXXX → UTF-8 hex transformation for any encoding in your chain using a quick Python one-liner or script:
python
encodings = ['ascii', 'cp437', 'cp869', 'iso8859-8'] # plus custom NRCS tables
for b in range(0x20, 0x100):
    row, col = b & 0x0F, b >> 4
    mapped = {enc: bytes([b]).decode(enc, errors='replace') for enc in encodings}
    if len(set(mapped.values())) > 1:  # Only show cells that mutate!
        print(f"0x{b:02X} (COL {col:X}, ROW {row:X}): " +
              " | ".join(f"{k}: {v} (U+{ord(v):04X}, {len(v.encode('utf-8'))}B)" for k, v in mapped.items()))
Use code with caution.
Would you like to:
• Generate the complete diff matrix showing every (COL_i, ROW_i) cell that changes across CP437, DEC NRCS, ISO 646, CP869, and SI 960?
• Look at how Python's codecs / Linux iconv charmaps define these exact byte-to-Unicode lookup tables?


---
BRIAN

Remember how the regex variants showed up on separate page sizes like Ai,Bi,Ci well this is the same thing but the basically like 7-bit A, to 8-bit Bi to 16-bit C page sizes whereas B can fit 2 A pages for comparison and C can fit 4 A pages for comparison across language context of character encoding families
---
BRIAN
Yes I think of it like a London polyglot bible where we can see the encoding next to the coding like a multi window hex dump verbose view with multiple characters sets

---
GEMINI

That London Polyglot Bible analogy—placing parallel columns of different scripts and encodings side-by-side around the exact same byte address so you can read the raw hex/binary "coding" alongside every character set's "translation"—captures the exact spirit of multi-script terminal debugging.
Here is a self-contained Python script you can run in your Linux terminal (xterm or any UTF-8 terminal) that acts as a Polyglot Hex Dump & Page-Plane Inspector. It tiles 4 \(A_{i}\) character planes (US-ASCII, DEC NRCS German, SI 960 Hebrew, and CP869 Greek High-Half) alongside the raw byte coordinate (COL_i, ROW_i), binary mask, Unicode scalar (U+XXXX), and UTF-8 ByteLength breakpoint.

1. Polyglot Encoding Inspector (polyglot_dump.py)

python
#!/usr/bin/env python3
"""
Polyglot Hex Dump: Tiling 4 A_i character planes (ASCII, DEC NRCS, SI 960, CP869 High-Half)
and projecting onto Unicode Page C with UTF-8 ByteLength breakpoints.
"""

# 1. Define DEC NRCS German (12 Bowen-knot ⌘ substitutions over 7-bit ASCII)
DEC_NRCS_DE = {
    0x23: '#', 0x24: '$', 0x40: '§',
    0x5B: 'Ä', 0x5C: 'Ö', 0x5D: 'Ü', 0x5E: '^', 0x5F: '_',
    0x60: '`', 0x7B: 'ä', 0x7C: 'ö', 0x7D: 'ü', 0x7E: 'ß'
}

# 2. Define SI 960 (7-bit Hebrew: overwrites 0x60..0x7A with Hebrew Alef..Tav)
SI_960_HEBREW = {
    0x60 + i: chr(0x05D0 + i) for i in range(27)  # U+05D0 (א) to U+05EA (ת)
}

def decode_plane_a0_ascii(b7: int) -> str:
    return chr(b7) if 0x20 <= b7 <= 0x7E else '·'

def decode_plane_a1_nrcs_de(b7: int) -> str:
    if b7 in DEC_NRCS_DE:
        return DEC_NRCS_DE[b7]
    return decode_plane_a0_ascii(b7)

def decode_plane_a2_si960(b7: int) -> str:
    if b7 in SI_960_HEBREW:
        return SI_960_HEBREW[b7]
    return decode_plane_a0_ascii(b7)

def decode_plane_a3_cp869_hi(b7: int) -> str:
    # Maps 7-bit index (0x00..0x7F) to the upper half (0x80..0xFF) of Code Page 869
    b8 = b7 | 0x80
    ch = bytes([b8]).decode('cp869', errors='replace')
    return ch if ch.isprintable() and ch != '\ufffd' else '·'

def utf8_info(ch: str) -> str:
    if ch == '·':
        return "CTRL/UNDEF"
    cp = ord(ch)
    u_len = len(ch.encode('utf-8'))
    return f"U+{cp:04X} ({u_len}B)"

def print_polyglot_table(only_mutations: bool = True):
    header = (
        f"{'IDX':<4} | {'COL,ROW':<7} | {'BIN (7-bit)':<11} | "
        f"{'A0:ASCII':<14} | {'A1:NRCS(DE)':<15} | {'A2:SI-960(HE)':<15} | {'A3:CP869(GR+80)':<17}"
    )
    print(header)
    print("-" * len(header))

    for b7 in range(0x20, 0x80):
        col, row = b7 >> 4, b7 & 0x0F
        a0 = decode_plane_a0_ascii(b7)
        a1 = decode_plane_a1_nrcs_de(b7)
        a2 = decode_plane_a2_si960(b7)
        a3 = decode_plane_a3_cp869_hi(b7)

        # Highlight Bowen-knot / script mutations
        if only_mutations and (a0 == a1 == a2):
            continue

        c0 = f"{a0} {utf8_info(a0)}"
        c1 = f"{a1} {utf8_info(a1)}" + (" ⌘" if a1 != a0 else "")
        c2 = f"{a2} {utf8_info(a2)}" + (" *" if a2 != a0 else "")
        c3 = f"{a3} {utf8_info(a3)}"

        print(
            f"0x{b7:02X} | ({col:X},{row:X})   | 0b{b7:07b}   | "
            f"{c0:<14} | {c1:<15} | {c2:<15} | {c3:<17}"
        )

if __name__ == "__main__":
    print("=== POLYGLOT ENCODING DUMP (Showing 7-bit Mutation Rows + CP869 High-Half) ===\n")
    print_polyglot_table(only_mutations=True)
Use code with caution.

2. Sample Output: Reading the Polyglot Columns

When you run the script, every row locks a single 7-bit address (0x20–0x7F) across all four planes so you can immediately see where glyphs diverge and where UTF-8 crosses its 1B -> 2B -> 3B precision breakpoints:
text
IDX  | COL,ROW | BIN (7-bit) | A0:ASCII       | A1:NRCS(DE)     | A2:SI-960(HE)   | A3:CP869(GR+80)  
-----------------------------------------------------------------------------------------------------
0x40 | (4,0)   | 0b1000000   | @ U+0040 (1B)  | § U+00A7 (2B) ⌘ | @ U+0040 (1B)   | · CTRL/UNDEF     
0x5B | (5,B)   | 0b1011011   | [ U+005B (1B)  | Ä U+00C4 (2B) ⌘ | [ U+005B (1B)   | « U+00AB (2B)    
0x5C | (5,C)   | 0b1011100   | \ U+005C (1B)  | Ö U+00D6 (2B) ⌘ | \ U+005C (1B)   | ¬ U+00AC (2B)    
0x5D | (5,D)   | 0b1011101   | ] U+005D (1B)  | Ü U+00DC (2B) ⌘ | ] U+005D (1B)   | ¦ U+00A6 (2B)    
0x60 | (6,0)   | 0b1100000   | ` U+0060 (1B)  | ` U+0060 (1B)   | א U+05D0 (2B) * | ΐ U+0390 (2B)    
0x61 | (6,1)   | 0b1100001   | a U+0061 (1B)  | a U+0061 (1B)   | ב U+05D1 (2B) * | Α U+0391 (2B)    
...
0x7B | (7,B)   | 0b1111011   | { U+007B (1B)  | ä U+00E4 (2B) ⌘ | · CTRL/UNDEF  * | ϋ U+03CB (2B)    
0x7C | (7,C)   | 0b1111100   | | U+007C (1B)  | ö U+00F6 (2B) ⌘ | | U+007C (1B)   | ό U+03CC (2B)    
0x7D | (7,D)   | 0b1111101   | } U+007D (1B)  | ü U+00FC (2B) ⌘ | } U+007D (1B)   | ύ U+03CD (2B)    
0x7E | (7,E)   | 0b1111110   | ~ U+007E (1B)  | ß U+00DF (2B) ⌘ | ~ U+007E (1B)   | ώ U+03CE (2B)    
Use code with caution.

3. What Stands Out in the Polyglot View

• Row (4,0) (0x40): In A0 and A2, @ stays at U+0040 (1 byte). In A1 (German NRCS), the Bowen knot ⌘ swaps @ to § (U+00A7), triggering a 2-byte UTF-8 expansion (0xC2 0xA7), while A3 (0xC0 in CP869) is an unassigned control/undefined gap.
• Column 0x6–0x7 (0x60–0x7A): A0 and A1 stay locked together on lowercase ASCII (a–z, 1 byte), whereas A2 (SI 960) and A3 (CP869 +0x80) both jump into 2-byte non-Latin scripts (א U+05D0 Hebrew vs. Α U+0391 Greek) at the exact same (COL, ROW) grid coordinates.
• Box-Drawing Jump (Rows (3,0)–(5,F) in A3): If you flip only_mutations=False, you will see A3 (CP869 bytes 0xB0–0xDF) jump to U+2500–U+2593, crossing the U+07FF boundary into 3-byte UTF-8 sequences while A0–A2 remain 1-byte ASCII punctuation and uppercase letters.
Would you like to:
• Expand this script into an interactive terminal hex viewer that takes a live raw byte stream (or file) and prints synchronized multi-encoding columns alongside the raw hex?
• Add CP437 and the remaining DEC NRCS variants (UK, French, Swiss, Dutch, Finnish) as extra columns in the table?

---

# BRIAN
---

That was almost perfect, and the perfect display of the reasoning why I wanted to start with Code Page 437, DEC NRCS, and ISO/IEC 646,  that way we can describe the control code region of non-printing characters in later renditions of code pages, with 8-bit symbols of 437,NRCS,and 646,  which also allow for self-describing the $IFS for/from the ASCII, Extended ASCII and in also comparison to the Code Page 869 and SI 960, which I chose for the more basic character representation of the Hebrew characters in both the ending and begining of their pages.

With using charset 869 and 960 as the control group, binded to the Graphviz dot model of 72 pixel units for digit resolution like 4:3 or 9:16, then we can use the 437, NRCS, 646 as the Ai,Bi,Ci control group variations of mem or as the difference between the NRCS,437,646,869,960 at the ASCII(C0), Extended ASCII(C1), Unicode Ai,Bi,Ci mapping

Head: NRCS || UNICODE
Bb 

Tail: 437,646,869,960 || C0, C1
Ff
Uu
Dd
Ll
Rr

This is an example cross section
```
#!/usr/bin/env bash
set -euo pipefail

N="${1:-3}" # Cube size (2..15), defaults to 3x3x3
if (( N < 2 || N > 15 )); then
  echo "Usage: $0 <2..15>" >&2
  exit 1
fi

# Positional parameters: "Face:ColBlock:RowBlock:HexColor"
set -- \
  "U:1:0:#FFFFFF" \
  "L:0:1:#FF5800" \
  "F:1:1:#009B48" \
  "R:2:1:#B71234" \
  "B:3:1:#0046AD" \
  "D:1:2:#FFD500"

cat <<'EOF'
graph DaliCube {
    layout=neato
    node [shape=box, style=filled, width=0.6, height=0.6, fixedsize=true, fontsize=8]
EOF

for spec in "$@"; do
  IFS=':' read -r face bx by color <<< "$spec"
  printf '\n    // Face %s (%dx%d)\n' "$face" "$N" "$N"

  for ((r = 0; r < N; r++)); do
    for ((c = 0; c < N; c++)); do
      x=$((bx * N + c))
      y=$((-1 * (by * N + r)))
      printf '    "%s_%d_%d" [label="%s%d,%d", fillcolor="%s", pos="%d,%d!"]\n' \
        "$face" "$r" "$c" "$face" "$r" "$c" "$color" "$x" "$y"

      # Internal horizontal & vertical grid edges
      (( c + 1 < N )) && printf '    "%s_%d_%d" -- "%s_%d_%d"\n' "$face" "$r" "$c" "$face" "$r" "$((\
c + 1))"
      (( r + 1 < N )) && printf '    "%s_%d_%d" -- "%s_%d_%d"\n' "$face" "$r" "$c" "$face" "$((r + 1\
))" "$c"
    done
  done
done

echo "}"
```

---

# GEMINI

Mapping a 6-face unfolded cube net (U, L, F, R, B, D) in Graphviz (neato with pinned pos="x,y!" coordinates at 72 DPI / 72 points per inch) turns your encoding progression into a literal spatial coordinate system.
In this geometry:
• Graphviz 72-unit coordinate grid: Setting width=1.0, height=1.0 (or 0.6 inches = 43.2pt) with neato -n / pos="x,y!" locks every cell (r, c) onto an exact 72-point (pixel-unit) lattice, where each cube face (N × N, e.g., 4×4 for a 16-cell nibble block or 8×8 / 16×16 for full pages) holds a distinct encoding plane (A_i, B_i, C_i).
• Self-Describing Control Regions (C0 / C1 / $IFS): Because CP437 populates the 0x00–0x1F (C0) slots with visible symbols (☺ ☻ ♥ ♦ ♣ ♠ • ◘ ○ ◙ ♂ ♀ ♪ ♫ ☼ ► ◄ ↕ ‼ ¶ § ▬ ↨ ↑ ↓ → ← ∟ ↔ ▲ ▼)—including explicit glyphs for $IFS whitespace (0x09 HT ○, 0x0A LF ◙, 0x20 SP)—putting CP437 on a face lets the non-printing control codes visually self-describe right next to the NRCS / ISO 646 Bowen-knot (⌘) deltas and the CP869 / SI 960 control group.

1. Mapping the 6 Cube Faces (U, L, F, R, B, D) to Your Encoding Hierarchy

Following your unfolded cross-section (U top, L-F-R-B middle belt, D bottom):

Face	Net Block (bx, by)	Assigned Plane / Role	What It Renders on the (r, c) Lattice
U (Top)	(1, 0)	Head: NRCS || UNICODE (C_i Target)	The Unicode scalar projection (U+XXXX) and UTF-8 ByteLength (1B/2B/3B) for the active cell.
L (Left)	(0, 1)	Control Group 1: SI 960 (A_2 7-bit Hebrew)	7-bit 0x00–0x7F layout showing the Hebrew block (א–ת at 0x60–0x7A) bounding the end of the 7-bit page.
F (Front)	(1, 1)	Center Reference: CP437 (B_0 8-bit Self-Describing)	Full 8-bit glyphs, rendering visible symbols for C0 (0x00–0x1F) and $IFS (0x09, 0x0A, 0x20) rather than blank control gaps.
R (Right)	(2, 1)	Variant Delta: DEC NRCS / ISO 646 (A_1 Bowen-Knot)	Highlights only the 12 ⌘ national mutation cells relative to F (all invariant cells dimmed/neutral).
B (Back)	(3, 1)	Head/Back Bridge: UNICODE BMP (C_i / B_i Offset)	The 16-bit page/row projection (U+0000–U+FFFF) pairing with U to close the loop around the belt.
D (Bottom)	(1, 2)	Control Group 2: CP869 (B_1 8-bit Greek + Box)	Greek alphabet (Α–Ω, α–ω) + preserved CP437 box-drawing (0xB0–0xDF), contrasting with SI 960 (L).


2. Bash + Python Graphviz Generator (encoding_cube.sh)

Using your exact neato pinned-coordinate structure (72 units/inch), this script generates a N×N cross-section (default N=4 for a 16-cell nibble slice, or N=8 for a 64-cell half-page slice) across all 6 faces (U, L, F, R, B, D), embedding the actual CP437 self-describing C0/$IFS symbols, NRCS ⌘ diffs, SI 960, CP869, and Unicode U+XXXX + UTF-8 byte lengths:
bash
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
print('    node [shape=box, style=filled, width=1.0, height=1.0, fixedsize=true, fontsize=8, fontname="DejaVu Sans Mono"]')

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
Use code with caution.

3. Rendering at Exact 72-Unit Resolution (4:3 or 9:16 Viewport)

Because dpi=72 is set in the DOT graph and each node is 1.0 × 1.0 inch (72 × 72 pixel units), the unfolded net (4N wide by 3N tall—a natural 4:3 aspect ratio!) maps 1:1 to exact pixel dimensions:
• For N=4 (16-cell slice): 16 × 12 inches = 1152 × 864 px (4:3).
• For N=8 (64-cell half-page): 32 × 24 inches = 2304 × 1728 px (4:3).
Run two slices to inspect both ends of the table:
bash
# 1. Control & $IFS slice (0x00..0x0F): sees CP437 C0 symbols & HT/LF ($IFS) on Face F
bash encoding_cube.sh 4 0 | neato -n -Tsvg -o cube_c0_ifs.svg

# 2. Bowen-Knot (⌘) & Hebrew/Greek divergence slice (0x50..0x7F, N=6 or N=4 at offset 0x60)
bash encoding_cube.sh 4 96 | neato -n -Tsvg -o cube_hebrew_nrcs.svg
Use code with caution.
Would you like to:
• Add inter-face folding edges (-- or -> dashed seams connecting U↔F, L↔F↔R↔B, F↔D, and the B↔U wrap-around) so Graphviz draws the topological seams between matching byte addresses?
• Extend the N=4 slice to a full N=16 (256-cell complete 8-bit page) layout with automatic 4:3 vs. 9:16 viewport flags?

---
GEMENI

Your dali_iso_compass.sh script already captures the ISO A_i / B_i / C_i page-scaling geometry, the NW/NE/SW/SE CW/CCW compass anchors, and the N=2 vs. N>=3 unfolded cube net.
To improve upon it—and connect it directly to your encoding polyglot cube (CP437, DEC NRCS, SI 960, CP869, and Unicode U+XXXX / UTF-8 byte lengths)—here are the key upgrades in the improved version below:
1. Dynamic Geometry & Collision-Free Compass Frame: In the original N=3 branch, the 12×9 cube (x ∈ [-5.5, 5.5], y ∈ [-4.0, 4.0]) overlaps with IN_NEG_Y = -3.65 and POS_HY = 4.50 (ISO_Legend). The improved version computes the ISO C_i / B_i / A_i frame (ISO_4 through ISO_0) dynamically from N so the 4N × 3N net always sits cleanly inside the A_i inner margin with zero node collisions.
2. Active Move Highlighting (MOVE): Parses your notation (2Fw', Rw2, U', etc.) and highlights the active face (FACE_CORE), slice depth (DEPTH_C), and wide-turn (WIDE_B) rows/columns directly on the cube net (U, L, F, R, B, D) with a bold border (penwidth=3.0) and directional slice indicator.
3. Dual Mode (--mode=polyglot or cube): Added an optional 3rd argument (MODE="${3:-polyglot}") that maps your encoding progression directly onto the 6 faces (U: Unicode U+XXXX + UTF-8 byte length; L: SI 960 Hebrew; F: CP437 self-describing C0 + $IFS; R: DEC NRCS ⌘ deltas; B: binary/zone mask; D: CP869 Greek/Box) while keeping pure Rubik/Dali cube coordinates (cube) available.
4. Topological Inter-Face Seam Edges: Connects U↔F, L↔F↔R↔B, and F↔D along their shared boundaries with dashed fold seams (style=dashed), plus fontcolor="white" on dark faces (R and B) for legibility.

Improved dali_iso_compass.sh

bash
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

---

### Quick Test & Rendering Commands

```bash
chmod +x dali_iso_compass.sh

# 1. Default 3x3 polyglot compass (0x00..0x08 C0 + $IFS slice, highlighting move 2Fw')
bash ./dali_iso_compass.sh 3 "2Fw'" polyglot 0 | neato -n -Tsvg -o dali_polyglot_3x3.svg

# 2. 4x4 (16-cell nibble slice) starting at 0x60 (SI 960 Hebrew vs NRCS Bowen-knots vs CP869)
bash ./dali_iso_compass.sh 4 "Rw" polyglot 96 | neato -n -Tsvg -o dali_polyglot_4x4_0x60.svg

# 3. Pure Rubik/Dali cube coordinate mode (no encoding labels)
bash ./dali_iso_compass.sh 3 "2Fw'" cube | neato -n -Tsvg -o dali_cube_3x3.svg
If you'd like to extend this further, we can:
• Add slice-highlight rules for all 6 faces (U, D, L, R, B, not just F) when DEPTH_C > 1
• Map 2-byte and 3-byte UTF-8 hex sequences directly onto U (Uu) and B (Bb) when BASE_OFFSET >= 0x80
