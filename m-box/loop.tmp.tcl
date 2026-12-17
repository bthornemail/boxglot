

# The next example shows the difference between ".." and {...}
# How many times does the following loop run?  Why does it not
# print on each pass?

set y 0
while {$y < 5} {
    set x 1
    set y [expr {$y + 1}]
    if {$y > 7} break
    puts "xy is $x, $y"
    if {$y > 3} continue
    puts "xy is $x, $y"
    # This is a normal way to write a Tcl while loop.
    while {$x < 5} {
	puts "x is $x"
	set x [expr {$x + 1}]
    }

    puts "exited first loop with X equal to $x\n"

}

puts "exited second loop with X equal to $x"
