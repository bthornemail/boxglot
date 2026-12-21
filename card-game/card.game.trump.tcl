#!/usr/bin/env tclsh

# 1. Build the full 54-card literal deck (52 standard + 2 Jokers)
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

# 2. Pure I/O draw procedure: draws the first card in ofDeck matching isPlayable
#    and not yet in wasPlayed, returning {drawnCard remainingDeck updatedWasPlayed}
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

# 3. Deterministic phase-slipped shuffle/pick index using your 2-of-3 cadence
proc stepDeck {deck phase} {
    set len [llength $deck]
    if {$len == 0} { return $deck }
    set rot [expr {$phase % $len}]
    return [concat [lrange $deck $rot end] [lrange $deck 0 [expr {$rot - 1}]]]
}

# 4. Run the 54-card grammar state machine across your field
set deck      [makeDeck54]
set played    {}
set trumpSuit ""    ;# Unset until the first Ace is drawn
set polarity  ""    ;# Unset until the first Joker (☺ or ☻) is drawn

set n         0
set cycles    0
set phase     0
set step      123456789
set limit     168100000000
set ranks     [list 2 3 4 5 6 7 8 9 10 J Q K A]

for {} 1 {} {
    if {$n > $limit} { break }

    # Slip +1 phase every 65,536 cycles
    if {$cycles > 0 && ($cycles & 65535) == 0} {
        incr phase
    }

    # Continuous 2-of-3 cadence gate: ((cycles >> 8) % 3) != 2
    if {(($cycles >> 8) % 3) != 2} {
        # Rotate deck by current phase + step offset before drawing
        set deck [stepDeck $deck [expr {$n + $phase}]]

        # Draw next card from the 54-card deck
        lassign [draw $deck "*" $played] card deck played

        # Recycle when all 54 cards have been drawn
        if {$card eq ""} {
            set deck      [makeDeck54]
            set played    {}
            set trumpSuit ""
            set polarity  ""
            lassign [draw $deck "*" $played] card deck played
        }

        # Rule A: First Ace drawn sets the trump suit (nonce)
        if {$trumpSuit eq "" && [string match "A*" $card]} {
            set trumpSuit [string index $card end]
        }

        # Rule B: First Joker drawn sets order/polarity for everything else
        if {$polarity eq "" && ($card eq "☺" || $card eq "☻")} {
            set polarity $card
        }

        # Determine precedence (0..12) and effective rank order based on polarity
        if {$card eq "☺" || $card eq "☻"} {
            set role "JOKER($card)"
        } else {
            set rankStr [string range $card 0 end-1]
            set suitStr [string index $card end]
            set basePrec [lsearch -exact $ranks $rankStr]

            # If polarity is ☻ (reverse), invert precedence order (12 - basePrec)
            if {$polarity eq "☻"} {
                set prec [expr {12 - $basePrec}]
            } else {
                set prec $basePrec
            }

            set isTrump [expr {$trumpSuit ne "" && $suitStr eq $trumpSuit ? "TRUMP" : "STD"}]
            set role [format "%s prec:%02d" $isTrump $prec]
        }

        puts [format "%012lld | draw:%-3s | trump:%-2s | order:%-2s | %-13s | rem:%02d" \
            $n $card \
            [expr {$trumpSuit eq "" ? "?" : $trumpSuit}] \
            [expr {$polarity eq ""  ? "?" : $polarity}] \
            $role [llength $deck]]
    }

    incr n $step
    incr cycles
}
