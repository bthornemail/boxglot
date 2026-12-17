proc writeData {} {
    set path [file join [pwd]  bit.board.bin]

    set ch [open $path w]
    fconfigure $ch -translation binary
    puts -nonewline $ch [binary format "A4 i" "DATA" 42]
    close $ch

    set ch [open $path r]
    fconfigure $ch -translation binary
    set content [read $ch]
    close $ch

    binary scan $content "A4 i" tag size
    puts "tag:  $tag"
    puts "size: $size"
    puts "read [string length $content] bytes"

}
proc writeDoc {} {
    set path [file join [pwd] scores.bin]

    set ch [open $path w]
    fconfigure $ch -translation binary
    foreach {name score} {Jane 91 Ravi 78 Ola 85} {
	puts -nonewline $ch [binary format "A8 i" $name $score]
    }
    close $ch

    set ch [open $path r]
    fconfigure $ch -translation binary
    set content [read $ch]
    close $ch

    set count 0
    while {[binary scan $content "A8 i" name score] == 2} {
	puts "[string trim $name]: $score"
	incr count
	set content [string range $content 12 end]
    }
    puts "$count records, [file size $path] bytes"
}
