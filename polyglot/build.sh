for i in {1..12}; do
    echo "Number: $i"
    continue
    . ./polyglot_base.sh $i 0 cube | cat - > polyglot.$i.dot
    dot -Tsvg -Timap -Tgif -Tplain -O polyglot.$i.dot
done
for i in {13..16}; do
    echo "Number: $i"
    continue
    . ./polyglot_base.sh $i 0 cube | cat - > polyglot.$i.dot
    dot -Tsvg -Timap -Tgif -Tplain -O polyglot.$i.dot
done
for i in {17..20}; do
    echo "Number: $i"
    continue
    . ./polyglot_base.sh $i 0 cube | cat - > polyglot.$i.dot
    dot -Tsvg -Timap -Tgif -Tplain -O polyglot.$i.dot
done
for i in {24,32,36,48,60,64}; do
    echo "Number: $i"
    continue
    . ./polyglot_base.sh $i 0 cube | cat - > polyglot.$i.dot
    dot -Tsvg -Timap -Tgif -Tplain -O polyglot.$i.dot
done
