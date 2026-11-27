#!/usr/bin/env bash
# Generate the 65,536-bit (8,192-byte) data-only ELF64 + Unicode VM image.
# Layout is self-describing via a \037-delimited .map record file.
# EM_NONE / ET_REL: 0x0300 holds UTF-32LE VM opcodes, NOT x86-64 machine code.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="${1:-$HERE/../out/unicode_vm.bin}"
MAP="${OUT%.bin}.map"
mkdir -p "$(dirname "$OUT")"

python3 - "$OUT" "$MAP" <<'PY'
import hashlib
import struct
import sys

out_path, map_path = sys.argv[1], sys.argv[2]
buf = bytearray(8192)                       # 65,536 bits / 8 KB

# --- ELF64 header: 64 bytes (0x0000..0x003F) --------------------------------
e_ident = b'\x7fELF\x02\x01\x01' + b'\x00' * 9
buf[0x0000:0x0040] = struct.pack(
    '<16sHHIQQQIHHHHHH',
    e_ident,
    1,        # e_type = ET_REL (data-only container, not natively executable)
    0,        # e_machine = EM_NONE (0x0300 = UTF-32 VM opcodes, not x86-64)
    1,        # e_version
    0x0300,   # e_entry = Egyptian Format Controls composition entry
    0x0040,   # e_phoff = PT_LOAD immediately follows
    0,        # e_shoff
    0,        # e_flags
    64,       # e_ehsize
    56,       # e_phentsize
    1,        # e_phnum
    64,       # e_shentsize
    0,        # e_shnum
    0,        # e_shstrndx
)

# --- ELF64 PT_LOAD program header: 56 bytes (0x0040..0x0077) ---------------
buf[0x0040:0x0078] = struct.pack(
    '<IIQQQQQQ',
    1,        # p_type = PT_LOAD
    7,        # p_flags = PF_R | PF_W | PF_X
    0x0000,   # p_offset
    0x0000,   # p_vaddr
    0x0000,   # p_paddr
    8192,     # p_filesz
    8192,     # p_memsz
    0x1000,   # p_align
)

# --- Triangulation [Head | TailA, TailB] + 3-bit ECC / 5-bit tap ------------
# 63 and 127 are bitmasks (& 0x3F, & 0x7F), not coprimality claims:
#   gcd(60, 63)  = 3 -> stepping by 60 visits 21 of 63 slots
#   gcd(60, 127) = 1 -> stepping by 60 visits all 127 slots
# The 60-step angular cycle (deg60) is a separate index.
buf[0x0078:0x0080] = struct.pack('<BBBBBBBB', 8, 8, 4, 3, 5, 63, 127, 60)


def write_utf32_range(offset, start, end):
    for i, cp in enumerate(range(start, end + 1)):
        pos = offset + i * 4
        buf[pos:pos + 4] = struct.pack('<I', cp)


# --- 160-slot register bank + structural opcodes ---------------------------
write_utf32_range(0x0080, 0x10900, 0x1091F)   # 32 Phoenician
write_utf32_range(0x0100, 0x10980, 0x1099F)   # 32 Meroitic Hieroglyphs
write_utf32_range(0x0180, 0x109A0, 0x109FF)   # 96 Meroitic Cursive
write_utf32_range(0x0300, 0x13430, 0x1345F)   # 48 Egyptian format controls

# --- 16x16 Thue-Morse / XOR parity frame (256 bits = 32 bytes) -------------
for row in range(16):
    word = 0
    for col in range(16):
        bit = (bin(row).count('1') ^ bin(col).count('1')) & 1
        word |= bit << col
    buf[0x03C0 + row * 2:0x03C0 + row * 2 + 2] = struct.pack('<H', word)

# --- Deterministic 16-bit cross-section scratch field ----------------------
all_cps = list(range(0x10900, 0x10920)) + list(range(0x10980, 0x109A0)) + \
          list(range(0x109A0, 0x11000)) + list(range(0x13430, 0x13460))
for pos in range(0x03E0, len(buf), 4):
    buf[pos:pos + 4] = struct.pack('<I', all_cps[(pos // 4) % len(all_cps)])

with open(out_path, 'wb') as fh:
    fh.write(buf)

segments = [
    ('ELF64_HEADER',        0x0000, 0x0040, 'data-only ET_REL/EM_NONE, VM entry=0x0300, phoff=0x0040'),
    ('PT_LOAD',             0x0040, 0x0038, 'flat RWX 8192-byte field'),
    ('TRIANGULATION',       0x0078, 0x0008, 'head=8 tailA=8 tailB=4 ecc=3 tap=5; masks 0x3F/0x7F, cycle 60'),
    ('PHOENICIAN',          0x0080, 0x0080, 'U+10900..U+1091F x32 UTF-32LE'),
    ('MEROITIC_HIEROGLYPHS',0x0100, 0x0080, 'U+10980..U+1099F x32 UTF-32LE'),
    ('MEROITIC_CURSIVE',    0x0180, 0x0180, 'U+109A0..U+109FF x96 UTF-32LE'),
    ('EGYPTIAN_CONTROLS',   0x0300, 0x00C0, 'U+13430..U+1345F x48 UTF-32LE opcodes'),
    ('PARITY_FRAME',        0x03C0, 0x0020, '16x16 Thue-Morse XOR matrix'),
    ('CROSS_SECTION',       0x03E0, 0x1C20, 'deterministic 16-bit scratch field'),
]
with open(map_path, 'w', encoding='utf-8') as fh:
    for name, off, size, desc in segments:
        fh.write(f'{name}\0370x{off:04X}\0370x{size:X}\037{desc}\n')
    fh.write(f'SHA256\037-\037-\037{hashlib.sha256(buf).hexdigest()}\n')

print(f'wrote {out_path} ({len(buf)} bytes / {len(buf) * 8} bits)')
print(f'wrote {map_path} ({len(segments)} segments + SHA256)')
PY
