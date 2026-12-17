#
# Write a Tcl script to get a platform-independent program:
#
# Create a unique (mostly) file name for a Tcl program
set TMPDIR "/tmp"
if { [info exists ::env(TMPDIR)] } {
    set TMPDIR $::env(TMPDIR)
}
set tempFileName "$TMPDIR/prompt_[pid].tcl"
set tclFileName "$TMPDIR/query_[pid].tcl"

# Open the output file, and
# write the program to it

set outfl [open $tempFileName w]
puts $outfl {
    set len [gets stdin line]
    if {$len < 5} {exit -1}

    for {set i [expr {$len-1}]} {$i >= 0} {incr i -1} {
        append l2 [string range $line $i $i]
    }
    puts $l2
    exit 0
}

# Flush and close the file
flush $outfl
close $outfl
#
# Count the number of lines in a text file
#
set infile [open $tempFileName r]
set number 0

#
# gets with two arguments returns the length of the line,
# -1 if the end of the file is found
#
while { [gets $infile line] >= 0 } {
    incr number
}

puts [list Decimal position of the access pointer before: [tell $infile]]
set pos [tell $infile]
while { $pos > 0 } {
    puts [list Decimal position of the access pointer during $number:  [tell $infile]]
    seek $infile [set pos [expr $pos/2]]
    puts -nonewline stdout "$pos: "
}
puts [list Decimal position of the access pointer after: [tell $infile]]

close $infile

puts "Number of lines: $number"

#
# Also report it in an external file
#
set outfile [open tclFileName w]
puts $outfile "Number of lines: $number"
close $outfile
#
# Define a procedure that will return a sequence of integers
#
proc next_integer {{step 1}} {
    yield
    set i [expr {-$step}]
    while {1} {
	yield [incr i $step]
    }
}

#
# Define two coroutines - one for all integers
# and one that returns the even ones
#
coroutine next1 next_integer
coroutine next_even next_integer 2

#
# Print the first few
#
while {1} {
    set i1 [next1]
    set i2 [next_even]

    puts "$i1 -- $i2"

    if { $i2 > 10 } {
	break
    }
}


proc isEqual {} {
    set word [yield]

    set previous {}
    set doubleWords {}

    while { $word ne "" } {
	set equal [expr { $word eq $previous }]

	if { $equal } {
	    lappend doubleWords $word
	}

	set previous $word

	set word [yield $equal]
    }

    return $doubleWords
}
coroutine examine isEqual

foreach w {a b c d d e} {
    examine $w
}
puts "Double words: [examine {}]"
proc readWords {} {
    set file [yield]
    set infile [open $file]

    while { [gets $infile line] >= 0 } {
	#
	# Get rid of non-letters
	#
	regsub -all {[^a-zA-Z]} $line " " line
	set words [split $line]

	#
	# The examine the words
	#
	foreach word $words {
	    if { $word ne "" } {
		examine $word
	    }
	}
    }

    close $infile
    return [examine {}]
}
coroutine examine     isEqual
coroutine examineFile readWords

puts "Double words: [examineFile $tempFileName]"


# Define a standard procedure that uses 'yield'
proc count_up {max} {
    for {set i 1} {$i <= $max} {incr i} {
        yield $i
    }
    # Returning empty string signals completion
    return ""
}

# Instantiate the coroutine: coroutine <command_name> <proc_name> <args...>
# Note: Creating the coroutine immediately runs it up to the first 'yield'!
set val [coroutine my_gen count_up 3]

while {$val ne ""} {
    puts "Generated: $val"
    set val [my_gen] ;# Resume execution until the next yield
}


proc fibonacci {} {
    set a 0
    set b 1
    while {1} {
        yield $a
        lassign [list $b [expr {$a + $b}]] a b
    }
}

# Get the first number upon creation
puts [coroutine fib fibonacci] ;# -> 0

# Pull subsequent numbers manually
for {set i 0} {$i < 6} {incr i} {
    puts [fib]
}

# Clean up an infinite coroutine manually when done
rename fib ""



