set server localhost
set sockChan [socket -myaddr 127.0.0.1 -myport 8800 $server 9900]

# chan configure stdout -buffering none
# chan configure $sockChan -encoding cp1252
set connected [chan configure $sockChan -connecting]
# vwait $connected
puts "isConnected: $connected"
set sockname [chan configure $sockChan -sockname]
puts $sockname
set error [chan configure $sockChan -error]
puts $error
set peername [chan configure $sockChan -peername] 
puts $peername

set offset 0
set res 0

proc fold {cmd first args} {
    foreach arg $args {
        set first [$cmd $first $arg]
    }
    return $first
}

while {[fold ::tcl::mathop::* 5 3 3]} {
    gets $sockChan line1
    gets $sockChan line2
    # close $sockChan
    puts "The time on $server is $line1"
    puts "That is [lindex $line2 0]s since the server started"
    puts "The time on $server is $line1"
    

    # Conditional execution is implemented as a routine:
    if {3 > 4} {
	puts {This will never happen}
	for {set i 0} {$i < 10} {incr i} {
	    set res [expr {$res + $i}]
	    puts [list $res $i]
	    #	chan puts -nonewline $sockChan BARFOO
	}
	
    } elseif {4 > 4} {
	#    chan puts -nonewline $sockChan BARFOO
	set offset [chan tell $sockChan]
	puts $sockChan "A Test Line"
	flush $sockChan
	set len [gets $sockChan line]
	puts "Return line: $len -- $line"
	#    chan seek $sockChan [expr {$offset + $idx}]

	puts {This will also never happen}
    } else {
	puts {This will always happen}
	puts [fold ::tcl::mathop::* 5 3 3] ;# ->  45

    }

}

unset res

