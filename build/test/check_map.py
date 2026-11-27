#!/usr/bin/env python3
"""Assert that a Graphviz imap + dot pair is pixel-clean and meter-tagged."""
import itertools
import json
import re
import sys


def parse_imap(path):
    rects = []
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            m = re.match(r"^rect\s+(\S+)\s+(-?\d+),(-?\d+)\s+(-?\d+),(-?\d+)\s*$", line.strip())
            if m:
                href = m.group(1)
                x1, y1, x2, y2 = (int(v) for v in m.groups()[1:])
                rects.append((href, x1, y1, x2, y2))
    return rects


def parse_dot(path):
    text = open(path, encoding="utf-8").read()
    page = re.search(r'page="([\d.]+),([\d.]+)"', text)
    w, h = (float(page.group(1)), float(page.group(2))) if page else (0.0, 0.0)
    nodes = len(re.findall(r'URL="#[^"]+"', text))
    meter = re.search(r'tooltip="meter ([^"]+)"', text)
    return w, h, nodes, meter.group(1) if meter else ""


def main():
    imap_path, dot_path = sys.argv[1], sys.argv[2]
    rects = parse_imap(imap_path)
    pw, ph, nodes, meter = parse_dot(dot_path)
    errors = []

    if len(rects) != nodes:
        errors.append(f"area/node mismatch: {len(rects)} areas vs {nodes} URL nodes")

    overlaps = sum(
        1
        for a, b in itertools.combinations(rects, 2)
        if max(a[1], b[1]) < min(a[3], b[3]) and max(a[2], b[2]) < min(a[4], b[4])
    )
    if overlaps:
        errors.append(f"{overlaps} overlapping rectangles")

    pwpt, phpt = pw * 72, ph * 72
    outside = [r[0] for r in rects if r[1] < 0 or r[2] < 0 or r[3] > pwpt or r[4] > phpt]
    if outside:
        errors.append(f"{len(outside)} rects outside page {pwpt:.0f}x{phpt:.0f}pt")

    bad_hrefs = [
        r[0] for r in rects
        if not re.fullmatch(r"#[ULFRBD]_\d+_\d+|#legend", r[0])
    ]
    if bad_hrefs:
        errors.append(f"bad hrefs: {bad_hrefs[:3]}")

    xs = sorted({r[1] for r in rects if r[0] != "#legend"})
    pitches = sorted({xs[i + 1] - xs[i] for i in range(len(xs) - 1)}) if len(xs) > 1 else []
    if len(pitches) != 1:
        errors.append(f"non-uniform x pitch: {pitches[:6]}")

    if not meter:
        errors.append("legend tooltip carries no meter factors")

    report = {
        "imap": imap_path,
        "areas": len(rects),
        "url_nodes": nodes,
        "overlapping_rects": overlaps,
        "page_points": [int(pwpt), int(phpt)],
        "x_pitch_points": pitches,
        "meter": meter,
        "status": "PASS" if not errors else "FAIL",
    }
    print(json.dumps(report, indent=2))
    if errors:
        for e in errors:
            print("FAIL:", e, file=sys.stderr)
        sys.exit(1)
    print("PASS: cmap/imap geometry is non-overlapping and meter-tagged")


if __name__ == "__main__":
    main()
