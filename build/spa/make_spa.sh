#!/usr/bin/env bash
# Assemble the self-contained -Tplain SPA by embedding the local SVG artifacts.
# No server, no external JS/CSS, no fetch() needed at runtime.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
IMAGES="$ROOT/images"
TEMPLATE="$HERE/sliderule.template.html"
OUT="$HERE/sliderule.html"

python3 - "$IMAGES" "$TEMPLATE" "$OUT" <<'PY'
import json
import pathlib
import sys

images, template, out = map(pathlib.Path, sys.argv[1:4])
names = ['state.svg', 'frames.svg', 'coxeter-plane.svg', 'step.svg']
embedded = {}
for name in names:
    path = images / name
    if not path.exists():
        raise SystemExit(f'missing SVG artifact: {path}')
    embedded[name] = path.read_text(encoding='utf-8')

js = json.dumps(embedded, ensure_ascii=False).replace('</', '<\\/')
text = template.read_text(encoding='utf-8')
if '__EMBEDDED_SVGS__' not in text:
    raise SystemExit('template placeholder is missing')
out.write_text(text.replace('__EMBEDDED_SVGS__', js), encoding='utf-8')
print(f'wrote {out} ({out.stat().st_size} bytes, {len(embedded)} embedded SVGs)')
PY
