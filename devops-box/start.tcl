set host [exec hostname]
puts "Host:   $host"

set user [exec whoami]
puts "User:   $user"

set kernel [exec uname -r]
puts "Kernel: $kernel"

puts "PATH is [expr {[info exists env(PATH)] ? "set" : "missing"}]"
puts "APP_MODE before: [expr {[info exists env(APP_MODE)] ? $env(APP_MODE) : "not set"}]"

set env(APP_MODE) "testing"
puts "child sees APP_MODE=[exec printenv APP_MODE]"

unset env(APP_MODE)
puts "after unset: [exec sh -c {echo ${APP_MODE:-not set}}]"

set string "this is my test string"

puts "There are [string length $string] characters in \"$string\""

puts "[string index $string 1] is the second character in \"$string\""

puts "\"[string range $string 5 10]\" are characters between the 5'th and 10'th"

set plain [exec printf "alpha\nbeta\ngamma\n"]
puts "plain length: [string length $plain]"

set kept [exec -keepnewline printf "alpha\nbeta\ngamma\n"]
puts "kept length:  [string length $kept]"

foreach line [split $plain "\n"] {
    puts "line: $line"
}

puts "quiet success: '[exec true]'"

set rc [catch {exec sh -c {echo "warning: old config" >&2}} warning]
puts "stderr only, exit 0 -> code $rc: $warning"

set rc [catch {exec sh -c {echo "warning: old config" >&2} 2>@1} note]
puts "redirected with 2>@1 -> code $rc: $note"

set rc [catch {exec sh -c {echo "step one"; echo "disk full" >&2; exit 2}} result options]
puts "failed command -> code $rc"
puts "message:"
puts $result
puts "exit code: [lindex [dict get $options -errorcode] 2]"


set words {pear apple fig apple}
set text [join $words "\n"]

set counts [exec printf "%s\n" $text | sort | uniq -c | sort -rn]
puts "counts:"
puts $counts

set first [lindex [split [string trim $counts] "\n"] 0]
puts "most common: [string trim $first]"
set state "waiting"

after 100 {set state "first write"}
after 300 {
    puts "the 300 ms timer also ran"
    set state "second write"
}

vwait state
puts "vwait returned: $state"

vwait state
puts "vwait returned again: $state"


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
set ch [open {|sh -c "printf 'line one\nline two\nline three\n'"} r]

set count 0
while {[gets $ch line] >= 0} {
    incr count
    puts "$count: $line"
}
set status [close $ch]
puts "closed with status '$status'"

set bad [open {|sh -c "echo partial output; exit 5"} r]
puts "read: [string trim [read $bad]]"
puts "close raised: [catch {close $bad} msg] $msg"
puts "this script runs as pid [pid]"

set ch [open {|sleep 0.3} r]
set child [pid $ch]
puts "child command pid: $child"

if {[catch {exec kill -0 $child}] == 0} {
    puts "child is still running"
}
close $ch
puts "child has finished"


proc report {what} {
    puts "reminder: $what"
    after idle {puts "idle handler"}
after 0 {puts "zero-delay timer"}
after 200 {puts "timer at 200 ms"}

puts "before update"
update
puts "after update"

after 300 {set finished 1}
vwait finished

}

puts "main: scheduling"
after 200 [list report "tea is ready"]
after 400 [list report "call Jane"]
after 700 {set finished 1}

vwait finished
puts "main: loop finished"


set first [after 300 {puts "first timer"}]
set second [after 600 {puts "second timer"}]
puts "script behind $first: [lindex [after info $first] 0]"

after 50 {puts "timer at 50 ms"}
after idle {puts "idle handler"}
after idle {puts "second idle handler"}
after 100 {set finished 1}

puts "main: scheduled"
vwait finished

proc drop {id} {
    after cancel $id
    puts "cancelled $id"
}

after 100 [list drop $first]
after 800 {set finished 1}
vwait finished


