#!/data/data/com.termux/files/usr/bin/env bash
USER="devops"
LOGNAME="u0_a246"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COLORTERM=truecolor
EMAIL="bthornemail@gmailcom"
HOSTNAME="10.10.10.10"
NAME="ZIGUAROTH"
SHELL="/data/data/com.termux/files/usr/bin/env bash"
TMPDIR="${SCRIPT_DIR}/.tmp"
export PATH="$HOME/bin:$PATH"
export ORGANIZATION="ZIGUAROTH"

alias ec="$EMACSCLIENT -c -n"
alias edit="bash ${SCRIPT_DIR}/edit.sh"

# export EDITOR="$EMACSCLIENT -c"
export ALTERNATE_EDITOR=""
export VISUAL=$EDITOR
# Ensure custom local binaries are in your PATH
# export ALTERNATE_EDITOR=""
# export EDITOR="emacsclient -t"                  # $EDITOR opens in terminal
# export VISUAL="emacsclient -c -a emacs"         # $VISUAL opens in GUI mode

# Custom Terminal Prompt (PS1)
PS1='\[\e[0;32m\]\w\[\e[0m\] \[\e[0;97m\]\$\[\e[0m\] '

# Package Management Shortcuts
alias update="pkg update && pkg upgrade"
alias install="pkg install"

# Navigation & Directory Listing Shortcuts
alias ..="cd .."
alias ...="cd ../.."
alias ll="ls -la"
alias la="ls -A"

# Quality of Life Aliases
alias grep="grep --color=auto"
alias cls="clear"

