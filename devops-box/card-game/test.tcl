set triples [list ♥☺☺ ♥☺☻ ♥☻☺ ♥☻☻ ♦☺☺ ♦☺☻ ♦☻☺ ♦☻☻ ♣☺☺ ♣☺☻ ♣☻☺ ♣☻☻ ♠☺☺ ♠☺☻ ♠☻☺ ♠☻☻]
set suites [list ♥ ♦ ♣ ♠]
set jokers [list ☺ ☻]
set aces [list A]
set faces [list K Q J]
set digits [list 10 9 8 7 6 5 4 3 2]
set cards [list $jokers $aces $faces $digits]

foreach cardUp $cards 

foreach card $cardUp {
    foreach suite $suites {
    switch $card "☺" {puts ☺} "☻" {puts ☻}
	puts "$suite$card"
    }
}
}
