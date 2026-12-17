file=ascii.8.bit.txt
mapfile -t lines < "$file"
for line in "${lines[@]}"; do
    text=$(echo $line | grep -Po [[:digit:]]{8})
#    text = [[${line} =~ [[:digit:]]{8}]]
    printf '%s\n' "$text"
done
