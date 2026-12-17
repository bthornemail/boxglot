proc yieldm {value} {
    yieldto return -level 0 $value
}

proc allNumbers {} {
    yield
    set i 0
    while 1 {
        yield $i
        incr i 2
    }
}

coroutine nextNumber allNumbers

for {set i 0} {$i < 10} {incr i} {
    puts "received [nextNumber]"
}

rename nextNumber {}

coroutine accumulator apply {{} {
    set x 0
    while 1 {
        incr x [yield $x]
    }
}}
for {set i 0} {$i < 10} {incr i} {
    puts "$i -> [accumulator $i]"
}


proc filterByFactor {source n} {
    yield [info coroutine]
    while 1 {
        set x [$source]
        if {$x % $n} {
            yield $x
        }
    }
}

coroutine allNumbers apply {{} {while 1 {yield [incr x]}}}

coroutine eratosthenes apply {c {
    yield
    while 1 {
        set n [$c]
        yield $n
        set c [coroutine prime$n filterByFactor $c $n]
    }
}} allNumbers

for {set i 1} {$i <= 20} {incr i} {
    puts "prime#$i = [eratosthenes]"
}

proc juggler {name target {value ""}} {
    if {$value eq ""} {
        set value [yield [info coroutine]]
    }
    while {$value ne ""} {
        puts "$name : $value"
        set value [string range $value 0 end-1]
        lassign [yieldto $target $value] value
    }
}

coroutine j1 juggler Larry [
			    coroutine j2 juggler Curly [
							coroutine j3 juggler Moe j1]] "Nyuck!Nyuck!Nyuck!"

proc report {where level} {
    # Where was the caller called from?
    set ns [uplevel 2 {namespace current}]
    yield "made $where $level context=$ns name=[info coroutine]"
}
proc example {} {
    report outer [info level]
}


namespace eval Server {
    proc example {} {
        report inner [info level]
    }
    proc serverOpen {channel addr port} {
	global connected
	set connected 1
	fileevent $channel readable "readLine Server $channel"
	puts "OPENED channel: $channel"
        puts "making from [info level]"
        puts [coroutine coroEg example]
    }

    proc readLine {who channel} {
	global didRead
	if { [gets $channel line] < 0} {
	    fileevent $channel readable {}
	    after idle "close $channel;set out 1"
	} else {
	    puts "READ LINE: $line"
	    puts $channel "This is a return"
	    flush $channel;
	    set didRead 1
	}
    }

    set connected 0
    # catch {socket -server serverOpen 33000} server
    set server [socket -server serverOpen 33000]

    after 100 update

    set sock [socket -async 127.0.0.1 33000]
    vwait connected

    puts $sock "A Test Line"
    flush $sock
    vwait didRead
    set len [gets $sock line]
    puts "Return line: $len -- $line"

    catch {close $sock}
    vwait out
    close $server
}

namespace eval Socket {
    proc example {} {
        report inner [info level]
    }
    proc post {channel addr port} {
	puts "making from [info level]"
        puts [coroutine coroEg example]
     }
 
    proc readLine {who channel} {
	global didRead
	if { [gets $channel line] < 0} {
	    fileevent $channel readable {}
	    after idle "close $channel;set out 1"
	} else {
	    puts "READ LINE: $line"
	    puts $channel "This is a return"
	    flush $channel;
	    set didRead 1
	}
    }

#    set connected 0
    # catch {socket -server serverOpen 33000} server
#    set server [socket -server serverOpen 33000]

#    after 100 update

    set sock [socket -async 127.0.0.1 33000]
    vwait $sock

    puts $sock "A Test Line"
    flush $sock
#    vwait didRead
    set len [gets $sock line]
    puts "Return line: $len -- $line"

#    catch {close $sock}
    vwait out
#    close $server
}
