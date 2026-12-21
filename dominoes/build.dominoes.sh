# Print 0x1a through 0x3f in lowercase hex
# for ((i = 0x1F030; i <= 0x1F093; i++)); do
#  printf "\\U$(printf '%08x' "$i") "
# done
dominoes=()
for ((i = 0x1F030; i <= 0x1F093; i++)); do
  printf -v hex '%08x' "$i"
  printf -v tile "\\U$hex" 
  dominoes+=("<U+$hex> -- <$tile>")
done

# Print all tiles
echo "${dominoes[@]}"
printf "%s\n" "${dominoes[@]}"

# Print a specific tile (e.g., index 5)
echo "Pulled index 5 ${dominoes[5]}"
# Print 0x1a through 0x3f in lowercase hex
# for ((i = 0x1F030; i <= 0x1F093; i++)); do
#  printf "\\U$(printf '%08x' "$i") "
# done
