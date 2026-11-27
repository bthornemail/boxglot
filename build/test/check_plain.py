#!/usr/bin/env python3
"""Cross-check Graphviz -Tplain node records against emitted IMAP rectangles."""
import json
import re
import sys


def tokenize(line):
    """Split a -Tplain line, keeping quoted labels and backslash escapes intact."""
    out, cur, quoted, escaped = [], [], False, False
    for ch in line:
        if escaped:
            cur.append(ch)
            escaped = False
        elif ch == '\\':
            cur.append(ch)
            escaped = True
        elif ch == '"':
            quoted = not quoted
            cur.append(ch)
        elif ch.isspace() and not quoted:
            if cur:
                out.append(''.join(cur))
                cur = []
        else:
            cur.append(ch)
    if cur:
        out.append(''.join(cur))
    return out


def parse_plain(path):
    meta, nodes = None, {}
    with open(path, encoding='utf-8') as fh:
        for raw in fh:
            parts = tokenize(raw.strip())
            if not parts:
                continue
            if parts[0] == 'graph' and len(parts) >= 4:
                meta = {'scale': float(parts[1]), 'w': float(parts[2]), 'h': float(parts[3])}
            elif parts[0] == 'node' and len(parts) >= 6:
                nodes[parts[1]] = {
                    'x': float(parts[2]), 'y': float(parts[3]),
                    'w': float(parts[4]), 'h': float(parts[5]),
                    'label': parts[6] if len(parts) > 6 else '',
                }
    return meta or {'scale': 0, 'w': 0, 'h': 0}, nodes


def parse_imap_names(path):
    names = []
    with open(path, encoding='utf-8') as fh:
        for line in fh:
            m = re.match(r'^rect\s+(\S+)\s+', line.strip())
            if m:
                href = m.group(1).lstrip('#')
                names.append('MODEL_Legend' if href == 'legend' else href)
    return names


def pitches(values):
    vals = sorted(values)
    return sorted({round(vals[i + 1] - vals[i], 3) for i in range(len(vals) - 1)})


def main():
    plain_path, imap_path = sys.argv[1], sys.argv[2]
    meta, nodes = parse_plain(plain_path)
    names = parse_imap_names(imap_path)
    errors = []

    missing = [n for n in names if n not in nodes]
    if missing:
        errors.append(f'imap names absent from -Tplain: {missing[:3]}')

    grid = [n for n in names if re.fullmatch(r'[ULFRBD]_\d+_\d+', n)]
    if len(grid) < 4:
        errors.append(f'too few grid nodes in imap: {len(grid)}')
    # Several faces share a column/row, so 0.0 is expected; check the nonzero pitch.
    xp = [p for p in pitches(nodes[n]['x'] for n in grid if n in nodes) if p > 0]
    yp = [p for p in pitches(nodes[n]['y'] for n in grid if n in nodes) if p > 0]
    if xp != [2.0] or yp != [2.0]:
        errors.append(f'pitch mismatch: x={xp[:6]} y={yp[:6]} (expected [2.0] inches = 144pt)')

    if meta['scale'] != 1:
        errors.append(f'plain scale is {meta["scale"]}, pinned layout expects 1')

    report = {
        'plain': plain_path,
        'imap': imap_path,
        'graph_inches': [meta['w'], meta['h']],
        'plain_nodes': len(nodes),
        'imap_linked_nodes': len(names),
        'grid_nodes': len(grid),
        'x_pitch_inches': xp,
        'y_pitch_inches': yp,
        'status': 'PASS' if not errors else 'FAIL',
    }
    print(json.dumps(report, indent=2))
    if errors:
        for e in errors:
            print('FAIL:', e, file=sys.stderr)
        sys.exit(1)
    print('PASS: -Tplain node protocol matches imap coordinates and 144pt pitch')


if __name__ == '__main__':
    main()
