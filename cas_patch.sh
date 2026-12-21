#!/bin/sh
set -eu

# ===========================================================================
# cas_patch.sh — POSIX Atomic Compare-and-Exchange (diff -n + ed) Wrapper
#
# Performs reversible, idempotent state transitions (A <-> C <-> B) over stdin (-)
#
# Usage:
#   <stream> | ./cas_patch.sh <expected_series> <target_series> [iso_i] [N] [base] [mode] [head]
#
# Examples:
#   # 1. Step A -> C -> B over stdin (-)
#   ./polyglot_iso_apex.sh A 4 4 | ./cas_patch.sh A C 4 4 | ./cas_patch.sh C B 4 4
#
#   # 2. Reverse B -> C -> A back to original A
#   ./polyglot_iso_apex.sh B 4 4 | ./cas_patch.sh B C 4 4 | ./cas_patch.sh C A 4 4
#
#   # 3. Emit only the raw RCS delta (diff -n) instead of applying via ed
#   EMIT_DELTA=1 ./cas_patch.sh A C 4 4 < /dev/null
# ===========================================================================

if [ "$#" -lt 2 ]; then
  printf 'Usage: %s <A|C|B> <A|C|B> [iso_i:4] [N:4] [base:0] [mode:polyglot] [head:B]\n' "$0" >&2
  exit 2
fi

EXP_SERIES="$1"
TGT_SERIES="$2"
ISO_I="${3:-4}"
N="${4:-4}"
BASE="${5:-0}"
MODE="${6:-polyglot}"
HEAD_FACE="${7:-B}"
GEN="${APEX_GEN:-./polyglot_iso_apex.sh}"

# Create isolated POSIX temp workspace and clean up on exit
TMPDIR_CAS="$(mktemp -d "${TMPDIR:-/tmp}/cas_patch.XXXXXX")"
trap 'rm -rf "$TMPDIR_CAS"' EXIT INT TERM HUP

STDIN_FILE="$TMPDIR_CAS/stdin.dot"
EXP_FILE="$TMPDIR_CAS/expected.dot"
TGT_FILE="$TMPDIR_CAS/target.dot"
DELTA_FILE="$TMPDIR_CAS/delta.rcs"

# 1. Capture incoming stdin (-) unless EMIT_DELTA=1
if [ "${EMIT_DELTA:-0}" = "1" ]; then
  bash "$GEN" "$EXP_SERIES" "$ISO_I" "$N" "$BASE" "$MODE" "$HEAD_FACE" > "$EXP_FILE"
  bash "$GEN" "$TGT_SERIES" "$ISO_I" "$N" "$BASE" "$MODE" "$HEAD_FACE" > "$TGT_FILE"
  diff -n "$EXP_FILE" "$TGT_FILE" || true
  exit 0
fi

cat - > "$STDIN_FILE"

# 2. Generate reference expected & target states from polyglot_iso_apex.sh
bash "$GEN" "$EXP_SERIES" "$ISO_I" "$N" "$BASE" "$MODE" "$HEAD_FACE" > "$EXP_FILE"
bash "$GEN" "$TGT_SERIES" "$ISO_I" "$N" "$BASE" "$MODE" "$HEAD_FACE" > "$TGT_FILE"

# 3. Idempotence check: if stdin is ALREADY in TGT_SERIES, pass through unchanged (□ locked)
if cmp -s "$STDIN_FILE" "$TGT_FILE"; then
  printf '[CAS LOCKED] Stream already in target state %s%s (idempotent pass)\n' "$TGT_SERIES" "$ISO_I" >&2
  cat "$STDIN_FILE"
  exit 0
fi

# 4. Atomic Compare check: verify stdin matches EXP_SERIES before exchanging
if ! cmp -s "$STDIN_FILE" "$EXP_FILE"; then
  printf '[CAS ABORT] Precondition mismatch: stdin does not match expected state %s%s\n' "$EXP_SERIES" "$ISO_I" >&2
  exit 1
fi

# 5. Compute ed script (diff -e) and apply atomically via ed -s
diff -e "$EXP_FILE" "$TGT_FILE" > "$DELTA_FILE" || true

if [ -s "$DELTA_FILE" ]; then
  {
    cat "$DELTA_FILE"
    printf 'w\nq\n'
  } | ed -s "$STDIN_FILE" >/dev/null
fi

# Verify post-condition matches TGT_SERIES
if ! cmp -s "$STDIN_FILE" "$TGT_FILE"; then
  printf '[CAS ERROR] Post-ed state failed target verification for %s%s\n' "$TGT_SERIES" "$ISO_I" >&2
  exit 1
fi

printf '[CAS SWAP] %s%s -> %s%s committed (%s RCS delta lines)\n' \
  "$EXP_SERIES" "$ISO_I" "$TGT_SERIES" "$ISO_I" "$(wc -l < "$DELTA_FILE" | tr -d ' ')" >&2

cat "$STDIN_FILE"
