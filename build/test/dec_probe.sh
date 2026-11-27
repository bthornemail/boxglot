#!/usr/bin/env bash
# Hardware-accurate DEC family probe: drive ISO 2022 designation streams through
# luit on a pty and assert the ranked-lattice degree + codepoint congregation.
source "$(dirname "$0")/../lib/base.sh"

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
command -v luit >/dev/null || { echo "luit is required" >&2; exit 1; }

expected_degree() {       # expected_degree N terms...
  local want="$1"; shift
  local got
  got="$(dec_degree "$@")"
  [[ "$got" == "$want" ]] || { echo "degree: wanted $want got $got for $*" >&2; exit 1; }
}

expect_cps() {            # expect_cps HEXLIST terms payload locale
  local want="$1" terms="$2" payload="$3" locale="$4"
  dec_eval "$terms" "$payload" "$locale"
  (( DEC_MATCH == 1 )) || { echo "regex mismatch: $DEC_RECORD" >&2; exit 1; }
  [[ "$DEC_CPS" == "$want" ]] || {
    echo "cps: wanted $want got $DEC_CPS ($terms)" >&2; exit 1
  }
  printf 'order=%s degree=%s %s\n' "$DEC_CURRENT" "$DEC_DEGREE" "$DEC_RECORD"
}

# Degree is the highest active designation order, never an arithmetic sum.
expected_degree 0 B
expected_degree 1 K
expected_degree 2 0
expected_degree 3 '%5'
expected_degree 4 '"4'
expected_degree 5 '>'
expected_degree 5 B K 0 '%5' '"4' '>'

# luit round-trips: DEC Special, Hebrew 8-bit, Technical, ASCII zero-basis.
expect_cps '250C,2500,252C,2500,2510' 'B 0' '6c7177716b' ISO8859-1
expect_cps '05D0,05D1,05D2,05EA'      '"4'  'e0e1e2fa'    ISO8859-8
expect_cps '23B7,250C,2500,2320'      '>'   '21222324'    ISO8859-1
expect_cps '0041,0042'                'B'   '4142'        ISO8859-1

# Exact generated table sanity: no CP862 placeholder remains in the H8 column.
HEBREW_ROWS="$(dec_hebrew_rows)"
grep -q '^E0 05D0 ' <<< "$HEBREW_ROWS"
grep -q '^FA 05EA ' <<< "$HEBREW_ROWS"
grep -q '^FD 200E ' <<< "$HEBREW_ROWS"
grep -q '^FE 200F ' <<< "$HEBREW_ROWS"

printf 'PASS: DEC ranked designation lattice degree 0..5 and luit codepoint probes\n'
