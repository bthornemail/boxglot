#!/usr/bin/env tclsh

# 1. The 5 virtual rails & 82000-wide repetend window (step 41 -> 2000 intervals)
set rails     [list 11111111111 10000000000 123456789 987654321 9999999999]
set fieldMax  168100000000
set winSpan   82000          ;# {00000..82000..41} = 41 * 2000
set repStep   41

# 2. Exact 5-character repetend constants for 1/41 across 0d, 0x, 0o, 0b
set rep0d "02439"                      ;# (10^5 - 1) / 41 = 2439
set rep0x "063e7"                      ;# (16^5 - 1) / 41 = 25575 = 0x063e7
set rep0o "01437160307634061747"       ;# 20-digit octal cycle of 1/41
set rep0b "00000110001111100111"       ;# 20-bit binary cycle of 0x063e7

# 3. 8x16 Hex Matrix (Rows 0..3 = ☺ forward, Rows 4..7 = ☻ reverse)
set hexMatrix [list \
    [list 00 01 20 30 40 50 60 70 80 90 a0 b0 c0 d0 e0 f0] \
    [list 0f 1f 2f 3f 4f 5f 6f 7f 8f 9f af bf cf df ef ff] \
    [list 00 11 22 33 44 55 66 77 88 99 aa bb cc dd ee ff] \
    [list f0 f1 f2 f3 f4 f5 f6 f7 f8 f9 fa fb fc fd fe ff] \
    [list ff fe fd fc fb fa f9 f8 f7 f6 f5 f4 f3 f2 f1 f0] \
    [list ff ee dd cc bb aa 99 88 77 66 55 44 33 22 11 00] \
    [list ff ef df cf bf af 9f 8f 7f 6f 5f 4f 3f 2f 1f 0f] \
    [list f0 e0 d0 c0 b0 a0 90 80 70 60 50 40 30 20 10 00] \
]

set suits [list ♥ ♦ ♣ ♠]
set ranks [list 2 3 4 5 6 7 8 9 10 J Q K A]

proc makeDeck54 {} {
    global suits ranks
    set deck {}
    foreach s $suits { foreach r $ranks { lappend deck "${r}${s}" } }
    lappend deck "☺" "☻"
    return $deck
}

proc draw {ofDeck isPlayable wasPlayed} {
    set idx 0
    foreach card $ofDeck {
        if {$card in $wasPlayed} { incr idx; continue }
        if {$isPlayable eq "*" || $card in $isPlayable} {
            return [list $card [lreplace $ofDeck $idx $idx] [linsert $wasPlayed end $card]]
        }
        incr idx
    }
    return [list "" $ofDeck $wasPlayed]
}

proc stepDeck {deck phase} {
    set len [llength $deck]
    if {$len == 0} { return $deck }
    set rot [expr {$phase % $len}]
    return [concat [lrange $deck $rot end] [lrange $deck 0 [expr {$rot - 1}]]]
}

# Merge all 5 rails at a given cycle into a 5-byte XOR/repetend frame
proc merge5Rails {cycle trumpSuit polarity} {
    global rails fieldMax winSpan repStep hexMatrix suits rep0d rep0x rep0o rep0b

    set phase  [expr {$cycle >> 16}]
    set sIdx   [lsearch -exact $suits $trumpSuit]
    if {$sIdx  2000} { break } ;# Run across the 2000 ticks of {00000..82000..41}

	puts $trumpSuit
    if {(($cycle >> 8) % 3) != 2} {
        set deck [stepDeck $deck [expr {$cycle + ($cycle >> 16)}]]
        lassign [draw $deck "*" $played] card deck played

        if {$card eq ""} {
            set deck      [makeDeck54]
            set played    {}
            set trumpSuit ""
            set polarity  ""
            lassign [draw $deck "*" $played] card deck played
        }
        if {$trumpSuit eq "" && [string match "A*" $card]} {
            set trumpSuit [string index $card end]
        }
        if {$polarity eq "" && ($card eq "☺" || $card eq "☻")} {
            set polarity $card
        }

        lassign [merge5Rails $cycle $trumpSuit $polarity] rBytes rReps out0x out0b out0o out0d

        puts [format "c:%04d | %-3s (T:%s O:%s) | rails:[%s] | rep(0d/0x):[%s] | %s %s %s %s" \
            $cycle $card \
            [expr {$trumpSuit eq "" ? "?" : $trumpSuit}] \
            [expr {$polarity eq ""  ? "?" : $polarity}] \
            [join $rBytes " "] \
            [join $rReps " "] \
            $out0x $out0b $out0o $out0d]
    }

    incr cycle
}
