#!/data/data/com.termux/files/usr/bin/bash
rax=0
rbx=0

# Read lines
while read cmd; do
    case $cmd in
        "mov rax, "*)
            rax=${cmd#*, }
            ;;
        "mov rbx, "*)
            rbx=${cmd#*, }
            ;;
        "add rax, rbx")
            rax=$((rax + rbx))
            ;;
        "print")
            echo "RAX=$rax RBX=$rbx"
            ;;
    esac
done
