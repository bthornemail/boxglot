#!/usr/bin/env python3
"""
record_vtt_cast.py — Generates an Asciinema v2 (.cast) file locked to walkthrough.vtt
Usage:
  python3 record_vtt_cast.py walkthrough.vtt demo.cast
"""
import json
import re
import subprocess
import sys
import time

# Commands mapped 1-to-1 to the 5 cues in walkthrough.vtt
CUE_COMMANDS = [
    (
        "echo '=== [01] Minimal Quotient Kernel: (2^8 + 5^8 + 41^2 - 60) mod 41^2 = 829 = 20*41 + 9 -> 0x1D ==='\n"
        "python3 -c 's=2**8+5**8+41**2-60; m=s%1681; q,r=divmod(m,41); print(f\"sum={s} mod1681={m} -> {q}+{r}={q+r} (0x{q+r:02X})\")'"
    ),
    (
        "echo '=== [02] Coq Formal Verification (parity_organ_proof.v) ==='\n"
        "coqc parity_organ_proof.v && echo '[OK] All 8 theorems machine-checked in parity_organ_proof.vo'"
    ),
    (
        "echo '=== [03] Base-36 (/[A-Z0-9]/g, W=36) + K16 (0x1D) Algorithmic Modem ==='\n"
        "node modem_36.mjs"
    ),
    (
        "echo '=== [04] Atomic POSIX CAS Round-Trip (A4 -> C4 -> B4 -> C4 -> A4 + Idempotent Lock) ==='\n"
        "bash ./polyglot_iso_apex.sh A 4 4 > /tmp/cast_A4.dot && "
        "cat /tmp/cast_A4.dot | bash ./cas_patch.sh A C 4 4 | bash ./cas_patch.sh C B 4 4 | "
        "bash ./cas_patch.sh B C 4 4 | bash ./cas_patch.sh C A 4 4 | bash ./cas_patch.sh C A 4 4 > /tmp/cast_rt.dot && "
        "diff -s /tmp/cast_A4.dot /tmp/cast_rt.dot && rm -f /tmp/cast_A4.dot /tmp/cast_rt.dot"
    ),
    (
        "echo '=== [05] Full Workspace Check (make check) ==='\n"
        "make check"
    ),
]

def parse_vtt_timestamp(ts: str) -> float:
    h, m, s = ts.strip().split(":")
    return int(h) * 3600 + int(m) * 60 + float(s)

def parse_vtt(vtt_path: str):
    with open(vtt_path, "r", encoding="utf-8") as f:
        content = f.read()
    pattern = re.compile(
        r"(\d{2}:\d{2}:\d{2}\.\d{3})\s*-->\s*(\d{2}:\d{2}:\d{2}\.\d{3})\s*\n(.*?)(?=\n\n|\Z)",
        re.DOTALL,
    )
    cues = []
    for start_s, end_s, caption in pattern.findall(content):
        cues.append((parse_vtt_timestamp(start_s), parse_vtt_timestamp(end_s), caption.strip()))
    return cues

def type_text_events(events, start_t: float, end_t: float, prompt: str, cmd_display: str, output: str):
    """Distributes typing + command output evenly inside [start_t, end_t] for smooth canvas/video replay."""
    events.append([round(start_t, 3), "o", f"\r\n\x1b[1;33m{prompt}\x1b[0m "])
    type_window = min(1.2, (end_t - start_t) * 0.35)
    step = type_window / max(len(cmd_display), 1)
    t = start_t + 0.05
    for ch in cmd_display:
        events.append([round(t, 3), "o", ch])
        t += step
    events.append([round(t, 3), "o", "\r\n"])

    lines = output.splitlines()
    if not lines:
        return
    out_window = max(0.2, (end_t - t) * 0.85)
    line_step = out_window / len(lines)
    for line in lines:
        t += line_step
        events.append([round(min(t, end_t - 0.05), 3), "o", line + "\r\n"])

def main():
    vtt_file = sys.argv[1] if len(sys.argv) > 1 else "walkthrough.vtt"
    cast_file = sys.argv[2] if len(sys.argv) > 2 else "demo.cast"

    cues = parse_vtt(vtt_file)
    if len(cues) != len(CUE_COMMANDS):
        raise ValueError(f"Expected {len(CUE_COMMANDS)} cues in {vtt_file}, found {len(cues)}")

    events = []
    for (start_t, end_t, caption), shell_cmd in zip(cues, CUE_COMMANDS):
        # Emit Asciinema v2 marker ("m") at the exact VTT cue start for chapter seeking
        events.append([round(start_t, 3), "m", caption])

        proc = subprocess.run(
            ["bash", "-c", shell_cmd],
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
        )
        display_cmd = shell_cmd.splitlines()[-1]
        type_text_events(
            events,
            start_t,
            end_t,
            prompt="boxglot$",
            cmd_display=display_cmd,
            output=proc.stdout,
        )

    header = {
        "version": 2,
        "width": 100,
        "height": 30,
        "timestamp": int(time.time()),
        "title": "Boxglot / Parity Organ — VTT-Locked Walkthrough",
        "env": {"SHELL": "/bin/bash", "TERM": "xterm-256color"},
        "vtt_track": vtt_file,
    }

    with open(cast_file, "w", encoding="utf-8") as f:
        f.write(json.dumps(header) + "\n")
        for ev in events:
            f.write(json.dumps(ev) + "\n")

    print(f"[OK] Generated {cast_file} ({len(events)} frame-locked events from {vtt_file})")

if __name__ == "__main__":
    main()
