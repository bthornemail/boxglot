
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
