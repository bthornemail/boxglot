set triples [list ♥☺☺ ♥☺☻ ♥☻☺ ♥☻☻ ♦☺☺ ♦☺☻ ♦☻☺ ♦☻☻ ♣☺☺ ♣☺☻ ♣☻☺ ♣☻☻ ♠☺☺ ♠☺☻ ♠☻☺ ♠☻☻]
set suites [list ♥ ♦ ♣ ♠]
set cards [list 2 3 4 5 6 7 8 9 10]
set faces [list J Q K]
set aces [list A]
set jokers [list ☺ ☻]

#!/usr/bin/env tclsh

proc makeDeck54 {} {
    set suits [list ♥ ♦ ♣ ♠]
    set ranks [list 2 3 4 5 6 7 8 9 10 J Q K A]
    set deck {}
    foreach s $suits {
        foreach r $ranks {
            lappend deck "${r}${s}"
        }
    }
    lappend deck "☺" "☻"
    return $deck
}

proc draw {ofDeck isPlayable wasPlayed} {
    set idx 0
    foreach card $ofDeck {
        if {$card in $wasPlayed} {
            incr idx
            continue
        }
        if {$isPlayable eq "*" || $card in $isPlayable} {
            set remaining [lreplace $ofDeck $idx $idx]
            lappend wasPlayed $card
            return [list $card $remaining $wasPlayed]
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

# State initialization
set deck      [makeDeck54]
set played    {}
set trumpSuit ""
set polarity  ""
set prevPrec  -1

set n      0
set cycles 0
set phase  0
set step   [expr (2**8) * (5**8) * 41]
set limit  168100000000
set ranks  [list 2 3 4 5 6 7 8 9 10 J Q K A]

for {} 1 {} {
    if {$n > $limit} { break }

    # Slip +1 phase every 65,536 cycles
    if {$cycles > 0 && ($cycles & 65535) == 0} {
        incr phase
    }

    # Continuous 2-of-3 cadence gate: ((cycles >> 8) % 3) != 2
    if {(($cycles >> 8) % 3) != 2} {
        set deck [stepDeck $deck [expr {$n + $phase}]]
        lassign [draw $deck "*" $played] card deck played

        # Recycle all 54 cards once exhausted
        if {$card eq ""} {
            set deck      [makeDeck54]
            set played    {}
            set trumpSuit ""
            set polarity  ""
            set prevPrec  -1
            lassign [draw $deck "*" $played] card deck played
        }

        # Evaluate card role in the precedence grammar
        if {$card eq "☺" || $card eq "☻"} {
            if {$polarity eq ""} {
                set polarity $card
                set action "BIND_ORDER($card)"
            } else {
                set action "FLIP_PULSE($card)"
            }
        } else {
            set rankStr [string range $card 0 end-1]
            set suitStr [string index $card end]

            # First Ace binds trumpSuit (and itself acts as the initial escape)
            if {$trumpSuit eq "" && $rankStr eq "A"} {
                set trumpSuit $suitStr
                set action "BIND_TRUMP($suitStr)->ESCAPE"
                set prevPrec -1
            } elseif {$trumpSuit ne "" && $suitStr eq $trumpSuit} {
                # Any card of trumpSuit is an ESCAPE: resets precedence ladder
                set action "ESCAPE($card)"
                set prevPrec -1
            } else {
                # Standard non-trump precedence evaluation
                set basePrec [lsearch -exact $ranks $rankStr]
                set prec [expr {$polarity eq "☻" ? (12 - $basePrec) : $basePrec}]

                if {$prec > $prevPrec || ($prec == $prevPrec && $polarity eq "☻")} {
                    set action [format "SHIFT(p:%02d)" $prec]
                } else {
                    set action [format "REDUCE(p:%02d)" $prec]
                }
                set prevPrec $prec
            }
        }

        puts [format "%012lld | draw:%-3s | trump:%-2s | order:%-2s | %-22s | rem:%02d" \
            $n $card \
            [expr {$trumpSuit eq "" ? "?" : $trumpSuit}] \
            [expr {$polarity eq ""  ? "?" : $polarity}] \
            $action [llength $deck]]
    }

    incr n $step
    incr cycles
}
