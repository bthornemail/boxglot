Here is a step-by-step tutorial breaking down every Bash technique used in the dominoes script—plus a practice blueprint at the end so you can build the Unicode Playing Cards (U+1F0A0–U+1F0FF) block yourself.

Part 1: The 5 Core Patterns in the Script


1. Positional Parameters as a Lightweight Array (set -- & shift)

In Bash, $1, $2, $3, and "$@" are built-in variables that hold command-line arguments. You can overwrite them at any time using set -- to create a fast, zero-overhead list without declaring an array.
• Setting the list:bash
set -- Zeros Ones Twos Threes Fours Fives Sixes
# $1="Zeros", $2="Ones", ..., $7="Sixes"
# "$@" expands to all 7 items safely quoted
Use code with caution.
• Passing them into functions with shift:
Functions have their own local $1, $2, "$@". When you pass metadata first and "$@" second, shift N pops the metadata off the front so "$@" once again holds only your list:bash
my_func() {
  local header="$1"   # Grab $1
  local offset="$2"   # Grab $2
  shift 2             # Discard $1 and $2; $3 becomes the new $1!

  for item in "$@"; do
    echo "$header -> $item"
  done
}

my_func "GroupA" 100 "$@"
Use code with caution.

2. Here-Documents (<<EOF vs <<'EOF')

A here-document feeds multi-line blocks of text into a command (like cat) without needing dozens of echo statements.
• Unquoted delimiter (<<EOF): Bash expands $variables and $(commands) inside the block. Use this for dynamic templates:bash
name="Spades"
cat <<EOF
subgraph cluster_${name} {
EOF
Use code with caution.
• Quoted delimiter (<<'EOF'): Putting single quotes around EOF disables all variable expansion. Use this for static headers or footers where you want literal $ or " characters untouched:bash
cat <<'EOF'
graph PlayingCards {
    charset="UTF-8"
EOF
Use code with caution.
(Bonus: Here-Strings use <<< "$var" to feed a single string into a command's standard input, e.g., read -r a b <<< "Ace Spades".)

3. Hexadecimal Arithmetic & Unicode Formatting (printf -v)

Bash natively understands 0x hex numbers inside $(( ... )) arithmetic expressions, and printf converts them into formatted strings or UTF-8 characters.
• Math in hex:bash
base=0x1F0A0
card=$((base + 1))        # Evaluates in decimal (127137)
printf -v hex '%X' "$card" # Formats back to uppercase hex string: "1F0A1"
Use code with caution.
• Turning a code point into a live UTF-8 character:
Bash's \U escape sequence requires an 8-digit zero-padded hex number (%08x):bash
printf -v padded '%08x' "$card"   # "0001f0a1"
printf -v glyph "\\U$padded"      # Stores the actual 🂡 character in $glyph
Use code with caution.
(Using -v varname saves the result directly into a variable without spawning a slow subshell.)

4. Case Modification (${var^^})

Bash 4+ has built-in parameter expansion to change text case without calling tr or awk:
• ${var^^} → ALL UPPERCASE ("Spades" → "SPADES")
• ${var,,} → all lowercase ("Spades" → "spades")

5. Safe Strict Mode (set -euo pipefail)

Putting set -euo pipefail at the top catches typos early, with one arithmetic rule to remember:
• In Bash, (( expression )) returns exit status 1 if the result evaluates to 0.
• Always use pre-increment ((++i)) instead of post-increment ((i++)) when i starts at 0, because ((0++)) evaluates to 0 and triggers set -e to exit.

Part 2: Your Challenge — Playing Cards (U+1F0A0–U+1F0FF)

The Unicode Playing Cards block works almost identically to Domino Tiles! Here is the structure of that block so you can write your own generator script to test what you just learned:
1. Back of Card: U+1F0A0 (🂠 — PLAYING CARD BACK)
2. 4 Suits (16 code points each):
	• Spades: starts at 0x1F0A1 (🂡)
	• Hearts: starts at 0x1F0B1 (🂱)
	• Diamonds: starts at 0x1F0C1 (🃁)
	• Clubs: starts at 0x1F0D1 (🃑)
3. 14 Ranks inside each suit (offsets +0 through +13):
	• Ace, Two, Three, Four, Five, Six, Seven, Eight, Nine, Ten, Jack, Knight, Queen, King
	• (Note: Unicode includes a Knight card at offset +11 between Jack and Queen! Offsets +14 and +15 are unassigned/jokers, so your inner loop goes from 0 to 13.)

Starter Skeleton for You to Complete:

bash
#!/usr/bin/env bash
set -euo pipefail

# 1. Load the 14 ranks into positional parameters $1..$14
set -- Ace Two Three Four Five Six Seven Eight Nine Ten Jack Knight Queen King

emit_suit() {
  local suit_name="$1"
  local start_cp="$2"
  shift 2

  # TODO: Print the subgraph header using <<EOF
  # TODO: Loop over "$@" with a counter (0..13)
  # TODO: Compute cp=$((start_cp + idx)), format hex & glyph, and print the DOT edge
}

# TODO: Print graph header with <<'EOF'
# TODO: Call emit_suit for Spades (0x1F0A1), Hearts (0x1F0B1), Diamonds (0x1F0C1), Clubs (0x1F0D1)
Use code with caution.
Try writing and running your Playing Cards script—if you hit any syntax errors, want to skip the Knight card using a regex or continue statement, or want me to review your completed script, paste what you have and we can go through it!
