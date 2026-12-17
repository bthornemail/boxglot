source -encoding utf-8 [file join  [pwd]  state.tcl]

set path [file join [pwd] img.bin]

proc write {} {
    set ch [open $path w]
    fconfigure $ch -translation binary
    puts -nonewline $ch [binary format "A4 i" "DATA" 42]
    close $ch
}
proc read {} {
    set ch [open $path r]
    fconfigure $ch -translation binary
    set content [read $ch]
    close $ch
    binary scan $content "A4 i" tag size
    puts "tag:  $tag"
    puts "size: $size"
    puts "read [string length $content] bytes"
}
