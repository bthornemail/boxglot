#!/usr/bin/env python3
"""Inspect and validate the 8,192-byte data-only ELF64 + Unicode VM image.

This is the headless stand-in for radare2 (r2 -b 64). It checks the ELF64
header (ET_REL / EM_NONE: 0x0300 holds UTF-32 VM opcodes, not x86-64),
PT_LOAD segment, triangulation descriptor, four 160-slot register-bank
ranges as UTF-32LE, the 16x16 Thue-Morse parity frame, and the .map SHA256.
With --json it emits a compact record suitable for the SPA or test harness.

0x3F and 0x7F are bitmasks: gcd(60,63)=3 -> 21-slot orbit,
gcd(60,127)=1 -> full 127-slot orbit. The 60-step cycle is a separate index.
"""
import argparse
import hashlib
import json
import struct
import sys


def die(msg):
    print(f"FAIL: {msg}", file=sys.stderr)
    sys.exit(1)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("image", help="unicode_vm.bin")
    ap.add_argument("--map", help="unicode_vm.map (\\037-delimited segment records)")
    ap.add_argument("--json", action="store_true", help="emit machine-readable JSON")
    args = ap.parse_args()

    with open(args.image, "rb") as fh:
        buf = fh.read()
    if len(buf) != 8192:
        die(f"image is {len(buf)} bytes, expected 8192 (65,536 bits)")

    errors = []
    report = {"image": args.image, "bytes": len(buf), "bits": len(buf) * 8}

    # --- ELF64 header -------------------------------------------------------
    (ident, e_type, e_machine, e_version, e_entry, e_phoff, e_shoff,
     e_flags, e_ehsize, e_phentsize, e_phnum, e_shentsize, e_shnum,
     e_shstrndx) = struct.unpack_from("<16sHHIQQQIHHHHHH", buf, 0)
    elf = {
        "magic": ident[:4].hex(),
        "class": ident[4], "data": ident[5], "version": ident[6],
        "e_type": e_type, "e_machine": hex(e_machine),
        "e_entry": hex(e_entry), "e_phoff": hex(e_phoff),
        "e_ehsize": e_ehsize, "e_phentsize": e_phentsize, "e_phnum": e_phnum,
    }
    report["elf64_header"] = elf
    if ident[:4] != b"\x7fELF":
        errors.append("missing ELF magic")
    if (ident[4], ident[5], ident[6]) != (2, 1, 1):
        errors.append("expected ELFCLASS64 / ELFDATA2LSB / EV_CURRENT")
    if (e_type, e_machine, e_entry, e_phoff) != (1, 0, 0x0300, 0x0040):
        errors.append("expected ET_REL / EM_NONE / VM entry 0x0300 / phoff 0x0040")
    if (e_ehsize, e_phentsize, e_phnum) != (64, 56, 1):
        errors.append("bad header/program-header sizes")

    # --- PT_LOAD program header --------------------------------------------
    (p_type, p_flags, p_offset, p_vaddr, p_paddr, p_filesz, p_memsz,
     p_align) = struct.unpack_from("<IIQQQQQQ", buf, 0x40)
    phdr = {
        "p_type": p_type, "p_flags": p_flags,
        "p_offset": hex(p_offset), "p_vaddr": hex(p_vaddr),
        "p_filesz": p_filesz, "p_memsz": p_memsz, "p_align": hex(p_align),
    }
    report["pt_load"] = phdr
    if (p_type, p_flags, p_offset, p_vaddr) != (1, 7, 0, 0):
        errors.append("PT_LOAD RWX flags/offset mismatch")
    if (p_filesz, p_memsz) != (8192, 8192):
        errors.append("PT_LOAD does not cover the full 8 KB field")

    # --- Triangulation descriptor ------------------------------------------
    tri = struct.unpack_from("<8B", buf, 0x78)
    report["triangulation"] = {
        "head": tri[0], "tailA": tri[1], "tailB": tri[2],
        "ecc_bits": tri[3], "tap_bits": tri[4],
        "low_mask": hex(tri[5]), "high_mask": hex(tri[6]),
        "frame_cycle": tri[7],
        "orbit_60_over_63": tri[5] // 3, "orbit_60_over_127": tri[6],
    }
    if tri != (8, 8, 4, 3, 5, 63, 127, 60):
        errors.append("bad [Head | TailA, TailB] / 3+5 tap descriptor")

    # --- UTF-32LE inheritance ranges ---------------------------------------
    ranges = {
        "phoenician":       (0x0080, 0x10900, 0x1091F),
        "meroitic_hieroglyphs": (0x0100, 0x10980, 0x1099F),
        "meroitic_cursive":     (0x0180, 0x109A0, 0x109FF),
        "egyptian_controls":    (0x0300, 0x13430, 0x1345F),
    }
    codepoints = {}
    for name, (off, start, end) in ranges.items():
        words = [struct.unpack_from("<I", buf, off + i * 4)[0]
                 for i in range(end - start + 1)]
        codepoints[name] = {"first": hex(words[0]), "last": hex(words[-1]),
                            "count": len(words)}
        if words != list(range(start, end + 1)):
            errors.append(f"{name} UTF-32LE range mismatch")
    report["codepoint_tables"] = codepoints

    # --- 16x16 Thue-Morse parity frame -------------------------------------
    rows = [struct.unpack_from("<H", buf, 0x03C0 + r * 2)[0] for r in range(16)]
    frame = []
    for r, word in enumerate(rows):
        bits = [(word >> c) & 1 for c in range(16)]
        want = [(bin(r).count("1") ^ bin(c).count("1")) & 1 for c in range(16)]
        if bits != want:
            errors.append(f"parity frame row {r} mismatch")
        frame.append("".join(str(b) for b in bits))
    report["parity_frame"] = {"rows": 16, "cols": 16, "bit_rows": frame}

    # --- SHA256 from the .map record ---------------------------------------
    digest = hashlib.sha256(buf).hexdigest()
    report["sha256"] = digest
    if args.map:
        with open(args.map, encoding="utf-8") as fh:
            records = [line.rstrip("\n").split("\037") for line in fh if line.strip()]
        report["map_segments"] = [
            {"name": rec[0], "offset": rec[1], "size": rec[2], "note": rec[3]}
            for rec in records if rec[0] != "SHA256"
        ]
        map_digest = next((rec[3] for rec in records if rec[0] == "SHA256"), None)
        if map_digest != digest:
            errors.append(f"map SHA256 {map_digest} != image {digest}")

    report["status"] = "PASS" if not errors else "FAIL"
    if args.json:
        print(json.dumps(report, indent=2))
    else:
        print(f"ELF64 {elf['class']=} {elf['data']=} magic={elf['magic']} "
              f"type={elf['e_type']} machine={elf['e_machine']} (data-only) "
              f"VM-entry={elf['e_entry']} phoff={elf['e_phoff']}")
        print(f"PT_LOAD type={phdr['p_type']} flags={phdr['p_flags']} "
              f"size={phdr['p_filesz']}")
        print(f"triangulation {report['triangulation']}")
        for name, info in codepoints.items():
            print(f"  {name:22s} {info['count']:3d} {info['first']}..{info['last']}")
        print("16x16 parity frame (Thue-Morse XOR):")
        for row in frame:
            print("  " + row.replace("0", ".").replace("1", "#"))
        print(f"sha256 {digest}")
        print(f"status {report['status']}")
    if errors:
        for err in errors:
            print("FAIL:", err, file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
