#!/usr/bin/env bash
file=$(ascii -8 -a)

while IFS= read -r line || [[ -n "$line" ]]; do
if [[ "${line}" =~ [[:digit::{8}]] ]]; then
    printf '%s\n' "$text"
    fi
done < "$file"
