set header [binary format "A4 i" "RIFF" 1024]
puts "header length: [string length $header] bytes"

foreach spec {c s i W d} {
    puts "$spec -> [string length [binary format $spec 1]] bytes"
}


set record [binary format "A6 i s c" "sensor" 25 -3 7]

binary scan $record "A6 i s c" name temp offset flag
puts "name:   <$name>"
puts "temp:   $temp"
puts "offset: $offset"
puts "flag:   $flag"

binary scan $record H* hex
puts "hex:    $hex"


set value 16909060
set little [binary format i $value]
set big [binary format I $value]

binary scan $little H* lh
binary scan $big H* bh
puts "i: $lh"
puts "I: $bh"

binary scan $big i v
puts "big-endian bytes read as i: $v"
binary scan $little I v
puts "little-endian bytes read as I: $v"


set data [binary decode hex 89504e470d0a1a0a]

puts "hex:    [binary encode hex $data]"
puts "base64: [binary encode base64 $data]"

set back [binary decode base64 [binary encode base64 $data]]
puts "round trip ok: [expr {$back eq $data}]"
puts "decoded text: [binary decode hex 48656c6c6f]"

# _----

set path [file join [pwd] sample.bin]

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
