#!/data/data/com.termux/files/usr/bin/sh
LC_COLLATE=C ls -FCas "$@"

echo 'compiling...'
cc -c foo.c
cc -c bar.c
cc -c qux.c
cc -o myprog foo.o bar.o qux.o
echo 'done.'
clear
ls -al "$@"
