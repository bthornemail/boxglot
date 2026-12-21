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

