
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
