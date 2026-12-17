step=0;
declare -i period[step+1]
declare -A cycle[step/step+1]
period=(1 3 5 7 9 11 13 17 19)
cycle=("${period[@]}" "${period[@]}")
mapfile MYFILE < build.sh
echo ${MYFILE[@]}
echo ${MYFILE[0]}

echo "Period: ${period[@]}\nCycle: ${cycle[#@]}"
mapfile -t GEEKSFORGEEKS< <(printf "Item 1\nItem 2\nItem 3\n")
printf "%s\n" "${GEEKSFORGEEKS[@]}"
echo "Period: ${period[@]}\nCycle: ${MAPFILE}"
