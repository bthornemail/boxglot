#!/data/data/com.termux/files/usr/bin/env bash
for FILE in $(ascii -8 -a); do
    if [[ "${FILE}" =~ [[:digit:]]{8} ]]; then
        echo "<map ${FILE}>"
    fi
done
