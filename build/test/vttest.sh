#!/usr/bin/env bash
# Interactive DEC VT420 character-set test bench.
#
# vttest Menu 3 exercises NRCS, DEC Special Graphics, DEC Technical and
# ISO 2022 locking/single shifts. luit handles the same streams headlessly in
# test/dec_probe.sh; this launcher is for visual/hardware-accurate inspection.
set -euo pipefail

command -v xterm  >/dev/null || { echo "xterm is required" >&2; exit 1; }
command -v vttest >/dev/null || { echo "vttest is required" >&2; exit 1; }

if [[ -n "${DISPLAY:-}" ]]; then
  exec xterm -ti vt420 +u8 -en iso8859-1 -e vttest
elif command -v xvfb-run >/dev/null 2>&1; then
  exec xvfb-run -a xterm -ti vt420 +u8 -en iso8859-1 -e vttest
else
  echo "no DISPLAY and xvfb-run is missing; install xvfb" >&2
  exit 1
fi
