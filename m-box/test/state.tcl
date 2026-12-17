proc getBlockHeader {} {
    set record [binary format "A6 i s c" "sensor" 25 -3 7]

    binary scan $record "A6 i s c" name temp offset flag
    puts "name:   <$name>"
    puts "temp:   $temp"
    puts "offset: $offset"
    puts "flag:   $flag"

    binary scan $record H* hex
    puts "hex:    $hex"
}
proc getCharacterHeader {} {
    set signature [binary format H* 89504e470d0a1a0a]
    set chunk [binary format "I A4 I I c c c c c" 13 "IHDR" 800 600 8 2 0 0 0]
    set header $signature$chunk
    puts "header bytes: [string length $header]"

    binary scan $header "H16 x4 A4 I I c c c c c" magic type w h depth color comp filt inter
    puts "signature: $magic"
    puts "chunk:     $type ${w}x${h}"
    puts "depth $depth, color type $color, interlace $inter"

}
proc verifyEncoding {} {
    set data [binary decode hex 89504e470d0a1a0a]

    puts "hex:    [binary encode hex $data]"
    puts "base64: [binary encode base64 $data]"

    set back [binary decode base64 [binary encode base64 $data]]
    puts "round trip ok: [expr {$back eq $data}]"
    puts "decoded text: [binary decode hex 48656c6c6f]"
}
