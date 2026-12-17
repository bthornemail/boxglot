#!/data/data/com.termux/files/usr/bin/env bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
EMACS_INIT_DIR="${SCRIPT_DIR}/.config/emacs"
EMACS_LIB_DIR="${SCRIPT_DIR}/emacs.d"

echo "Script source directory: $SCRIPT_DIR"
emacs --quick --debug-init \
    --chdir $SCRIPT_DIR \
    --init-directory $EMACS_INIT_DIR \
    --directory $EMACS_LIB_DIR \
    --file edit.sh env.sh \
    +21:4 index.org
#    -q \
echo "COMPLETED: Script source directory: $SCRIPT_DIR";
