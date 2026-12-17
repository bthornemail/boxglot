myfunc() {
    Fruits=('Apple' 'Banana' 'Orange')
    for ((i = 0; i < 10; i++)); do
	Fruits=("${Fruits[@]}" $i)    # Push
	Fruits+=($i)                  # Also push
    done
    echo "${Fruits[@]@K}"
}

# result=$(myfunc)
echo "$(myfunc)"
