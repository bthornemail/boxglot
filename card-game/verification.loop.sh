total=168100000000
n=$total
digits=()

# Forward pass: peel off base-41 digits (least significant first)
while ((n > 0)); do
  digits+=($((n % 41)))
  ((n /= 41))
done

# Reverse pass: reconstruct and XOR out against total
reconstructed=0
for ((i = ${#digits[@]} - 1; i >= 0; i--)); do
  ((reconstructed = reconstructed * 41 + digits[i]))
  echo "$reconstructed"
done

((total ^= reconstructed))
