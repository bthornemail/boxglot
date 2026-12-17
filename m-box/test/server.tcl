# "coroutine" creates a new call stack, a new routine to enter that call stack,
# and then calls that routine.  "yield" suspends evaluation in that stack and
# returns control to the calling stack:
proc countdown count {
    # send something back to the creator of the coroutine, effectively pausing
    # this call stack for the time being.
    yield [info coroutine]
    while {$count > 1} {
        yield [incr count -1]
    }
    return 0
}

coroutine a apply {{} {
    set request [yield]
    coroutine countdown1 countdown 10
    puts [countdown1] ;# -> 2 
#    while 1 {
        if {[string match *huh?* $request]} {
            set request [pass c salt]
        } else {
            set request [pass b huh?]
        }
#    }
}}

coroutine b apply {{} {
    set request [yield]
        coroutine countdown1 countdown 30
    puts [countdown1] ;# -> 2 

#    while 1 {
        set response [pass c $request]
        puts [list [info coroutine] is now yielding]
        set request [pass a $response]
	puts $request
#    }
}}

coroutine c apply {{} {
    set request [yield]
    coroutine countdown1 countdown 15
    puts [countdown1] ;# -> 2 
#    while 1 {
        if {[string match *salt* $request]} {
            set request [pass b salt]
        } else {
            set request [pass a huh?]
        }
#    }
}}


# Coroutine stacks can yield control to each other:

proc pass {whom args} {
    return [yieldto $whom {*}$args]
}

set steps {download unpack verify install}
set total [llength $steps]
set index 0

proc advance {} {
    global steps total index
    set name [lindex $steps $index]
    incr index
    set percent [expr {$index * 100 / $total}]
    puts "[format %3d%% $percent]  $name"
    if {$index < $total} {
        after 12 advance
    } else {
        set ::done 1
    }
}
proc call {proxy reflect args} {
#    global a b c
#    yield [info coroutine]
#    upvar $response reflect
    puts "New Client\nProxy: $proxy\nReflect: $reflect\nArguments:\n$args"
#    set request [yield]
#    puts proxy
#    set result [pass c {please pass the salt}]
#    set result [pass a {please pass the pepper}]
#    puts [list yield]
#    set request {pass a salt}
#    yield [incr 0]
    set result [pass b {please pass the salt}]
    puts [list got the $result]
#    puts [list got the $result]
#    return 0
}
proc Server {startTime channel clientaddr clientport} {
    global steps total index
    puts "Connection from $clientaddr registered"
    set now [clock seconds]
    puts $channel [clock format $now]
    puts $channel "[expr {$now - $startTime}] since start"
    coroutine client call {steps total} index
    coroutine countdown1 countdown 3
    coroutine countdown2 countdown 5
    puts [countdown1] ;# -> 2 
    puts [countdown2] ;# -> 4 
    puts [countdown1] ;# -> 1 
    puts [countdown1] ;# -> 0 
    catch {
	# get things moving
#	a
#	while 1 {
#	    if {$channel != ""} {
#		coroutine client a 5
#	    } else {
#		puts [countdown1] ;# -> 0 
#	    }
#	}
	puts "starting $total steps"
	after 12 advance
	vwait done
	puts "all $total steps finished"
    } cres copts 
    puts $cres    
    puts $channel BARFO0
    
#    close $channel
}

socket -server [list Server [clock seconds]] 9900
vwait forever
