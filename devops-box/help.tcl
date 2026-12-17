set chapters [set a {Evaluation & Substitutions 3: Grouping arguments with []}]
puts $chapters

set y [set x "def"]
puts "Remember that set returns the new value of the variable: X: $x Y: $y\n"

set z {[set x "This is a string within quotes within braces"]}
puts "Note the curly braces: $z\n"

set a "[set x {This is a string within braces within quotes}]"
puts "See how the set is executed: $a"
puts "\$x is: $x\n"

set b "\[set y {This is a string within braces within quotes}]"
# Note the \ escapes the bracket, and must be doubled to be a
# literal character in double quotes

puts "A simple substitution: $x\n"
puts "Note the \\ escapes the bracket:\n \$b is: $b"
puts "\$y is: $y"

proc query {first  {second ""} args} {
    if {$second eq ""} {
        puts "There is only one argument and it is: $first"
        return 1
    } else {
        if {$args eq ""} {
            puts "There are two arguments - $first and $second"
            return 2
        } else {
            puts "There are many arguments - $first and $second and $args"
            return "many"
        }
    }
}
proc prompt { {data ""} {offset 0} args} {
    set x "ONE"
    set y 1
    set z ONE

    # This is probably the easiest and cleanest form of the command
    # to remember:
    switch $x {
	"$z" {
	    set y1 [expr {$y+1}]
	    puts "MATCH \$z. $y + $z is $y1"
	}
	ONE {
	    set y1 [expr {$y+1}]
	    puts "MATCH ONE. $y + one is $y1"
	}
	TWO {
	    set y1 [expr {$y+2}]
	    puts "MATCH TWO. $y + two is $y1"
	}
	THREE {
	    set y1 [expr {$y+3}]
	    puts "MATCH THREE. $y + three is $y1"
	}
	default {
#	    puts "$x is NOT A MATCH"
	    puts "offset: $data"
	    puts "offset: $offset"
	}
    }


    switch $x "$z" {
	set y1 [expr {$y+1}]
	puts "MATCH \$z. $y + $z is $y1"
    } ONE {
	set y1 [expr {$y+1}]
	puts "MATCH ONE. $y + one is $y1"
    } TWO {
	set y1 [expr {$y+2}]
	puts "MATCH TWO. $y + two is $y1"
    } THREE {
	set y1 [expr {$y+3}]
	puts "MATCH THREE. $y + three is $y1"
    } default {
	puts "$x does not match any of these choices"
    }


    switch $x "ONE" "puts ONE=1" "TWO" "puts TWO=2" "default" "puts NO_MATCH"

    switch $x \
	"ONE"     "puts ONE=1"  \
	"TWO"     "puts TWO=2" \
	"default"     "puts NO_MATCH";
    
}

set count1 [query ONE]
set count2 [query ONE TWO]
set count3 [query ONE TWO THREE ]
set count4 [query ONE TWO THREE FOUR]

puts "The query was called with $count1, $count2, $count3, and $count4 Arguments"
