#!/data/data/com.termux/files/usr/bin/env bash
mkdir -p dec
ascii -d -a > dec/ascii
rev dec/ascii > dec/iicsa
tac dec/ascii > dec/sacii
cat dec/iicsa dec/ascii dec/sacii > dec/asc
rev dec/asc > dec/iicsa.asc
tac dec/asc > dec/sacii.asc
diff -y dec/iicsa.asc dec/sacii.asc > dec/ascii.asc
