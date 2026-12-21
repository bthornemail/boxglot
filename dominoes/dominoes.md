Here is a self-contained Bash script that generates a complete double-six set of 28 domino SVG files (from 0-0 to 6-6) with zero external dependencies.

generate_dominoes.sh

bash
#!/usr/bin/env bash

# Output directory
OUT_DIR="dominoes_svg"
mkdir -p "$OUT_DIR"

# Maximum pips per half (6 = standard double-six set of 28 tiles; 9 = double-nine set of 55 tiles)
MAX_PIPS=6

# Function to output SVG <circle> elements for a given pip count (0-9) and vertical offset
draw_pips() {
  local count=$1
  local offset_y=$2
  local r=7 # Pip radius

  # 3x3 grid coordinates for a 100x100 half-tile
  local left=25 mid=50 right=75
  local top=$((25 + offset_y))
  local center=$((50 + offset_y))
  local bottom=$((75 + offset_y))

  # Center pip (used for odd numbers: 1, 3, 5, 7, 9)
  if (( count % 2 == 1 )); then
    echo "  <circle cx=\"$mid\" cy=\"$center\" r=\"$r\" fill=\"#111\" />"
  fi

  # Top-left & Bottom-right (used for >= 2)
  if (( count >= 2 )); then
    echo "  <circle cx=\"$left\" cy=\"$top\" r=\"$r\" fill=\"#111\" />"
    echo "  <circle cx=\"$right\" cy=\"$bottom\" r=\"$r\" fill=\"#111\" />"
  fi

  # Top-right & Bottom-left (used for >= 4)
  if (( count >= 4 )); then
    echo "  <circle cx=\"$right\" cy=\"$top\" r=\"$r\" fill=\"#111\" />"
    echo "  <circle cx=\"$left\" cy=\"$bottom\" r=\"$r\" fill=\"#111\" />"
  fi

  # Middle-left & Middle-right (used for >= 6)
  if (( count >= 6 )); then
    echo "  <circle cx=\"$left\" cy=\"$center\" r=\"$r\" fill=\"#111\" />"
    echo "  <circle cx=\"$right\" cy=\"$center\" r=\"$r\" fill=\"#111\" />"
  fi

  # Top-middle & Bottom-middle (used for >= 8)
  if (( count >= 8 )); then
    echo "  <circle cx=\"$mid\" cy=\"$top\" r=\"$r\" fill=\"#111\" />"
    echo "  <circle cx=\"$mid\" cy=\"$bottom\" r=\"$r\" fill=\"#111\" />"
  fi
}

# Loop through all unique domino combinations
count=0
for (( i=0; i<=MAX_PIPS; i++ )); do
  for (( j=i; j<=MAX_PIPS; j++ )); do
    filename="$OUT_DIR/domino_${i}_${j}.svg"

    cat <<EOF > "$filename"
<svg xmlns="http://w3.org" viewBox="0 0 100 200" width="100" height="200">
  <!-- Tile Background -->
  <rect x="2" y="2" width="96" height="196" rx="12" ry="12" fill="#ffffff" stroke="#111111" stroke-width="4" />
  <!-- Center Divider Line -->
  <line x1="12" y1="100" x2="88" y2="100" stroke="#111111" stroke-width="3" stroke-linecap="round" />
  <!-- Top Half Pips ($i) -->
$(draw_pips "$i" 0)
  <!-- Bottom Half Pips ($j) -->
$(draw_pips "$j" 100)
</svg>
EOF
    ((count++))
  done
done

echo "Generated $count domino SVG files in ./$OUT_DIR/"
Use code with caution.
Copied to clipboard.

How to Run It

1. Save the code to a file named generate_dominoes.sh.
2. Make it executable and run it:bash
chmod +x generate_dominoes.sh
./generate_dominoes.sh
Use code with caution.

Key Features

• Pure Bash: Uses arithmetic evaluation and heredocs (cat <<EOF) so you don't need Python, ImageMagick, or Node.js installed.
• Scalable Sets: Supports up to double-nine sets (0–9 pips per side) just by changing MAX_PIPS=6 to MAX_PIPS=9 at the top of the script.
• Clean Geometry: Uses a 100x200 viewBox with rounded corners (rx="12"), a center divider bar, and symmetrical 3×3 pip placement.
If you'd like to customize the output, I can adjust the script to:
• Generate a single combined sprite sheet or grid SVG instead of separate files
• Add traditional colored pips (different colors per number) or a dark-mode theme
• Output horizontal tiles instead of vertical ones
