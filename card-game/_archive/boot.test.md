Putting the loop and the XOR verification together gives you a self-contained round-trip loop—just keep a copy of the original value before n is divided down to 0.

Complete Round-Trip Script

bash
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
done

((total ^= reconstructed))
echo "Remainder mask: $total"   # 0
Use code with caution.

Doing It Without Reversing (p multiplier)

If you want to avoid walking the array backwards, multiply each digit by its place value (p *= 41) during the same loop:
bash
total=168100000000
n=$total
p=1
reconstructed=0

while ((n > 0)); do
  d=$((n % 41))
  echo "$d"
  ((reconstructed += d * p, p *= 41, n /= 41))
done

((total ^= reconstructed)) && echo "Mismatch: $total"
Use code with caution.
If you'd like to extend this to multiple numbers/test cases, custom character mapping, or strict POSIX sh compatibility (without Bash arrays or ((...))), let me know what you're aiming for.
