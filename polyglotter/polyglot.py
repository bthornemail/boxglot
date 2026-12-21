
encodings = ['ascii', 'cp437', 'cp869', 'iso8859-8'] # plus custom NRCS tables
for b in range(0x20, 0x100):
    row, col = b & 0x0F, b >> 4
    mapped = {enc: bytes([b]).decode(enc, errors='replace') for enc in encodings}
    if len(set(mapped.values())) > 1:  # Only show cells that mutate!
        print(f"0x{b:02X} (COL {col:X}, ROW {row:X}): " +
              " | ".join(f"{k}: {v} (U+{ord(v):04X}, {len(v.encode('utf-8'))}B)" for k, v in mapped.items()))

