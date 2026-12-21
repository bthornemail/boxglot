file=dali_iso_compass
file2=dali.prime.compass
v1=plain
v2=cmap
v3=gif
v4=svg
for i in {1..3}; do
    echo "Number: $i"
#    continue
    . ./$file2.sh $i | cat - > $file2.$i
    dot -T$v1 -T$v2 -T$v3 -T$v4 -O $file2.$i
done
for i in {1..12}; do
    echo "Number: $i"
    continue
    . ./$file.sh $i | cat - > $file.$i
    dot -T$v1 -T$v2 -T$v3 -T$v4 -O $file.$i
done
for i in {13..16}; do
    echo "Number: $i"
    continue
    . ./$file.sh $i | cat - > $file.$i
    dot -T$v1 -T$v2 -T$v3 -T$v4 -O $file.$i
done
for i in {17..20}; do
    echo "Number: $i"
    continue
    . ./$file.sh $i | cat - > $file.$i
    dot -T$v1 -T$v2 -T$v3 -T$v4 -O $file.$i
done
for i in {24,32,36,48,60,64}; do
    echo "Number: $i"
    continue
    . ./$file.sh $i | cat - > $file.$i
    dot -T$v1 -T$v2 -T$v3 -T$v4 -O $file.$i
done
