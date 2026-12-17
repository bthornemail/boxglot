set firstName Brian
set lastName Thorne
set alias Ziguaroth
set roles {Minister "Speaker for the Untitled" developer}
set domains {universal-life-protocol matroid-garden 10.10.10.10}

puts "Hello, $firstName,\nWelcome to the Universe of ${alias}."
puts "This is a list of known $domains"

set a 0
set b 0
set x "a b c"
puts "Item at index 2 of the list {$x} is: [lindex $x 2]\n"

set y [split 7/4/1776 "/"]
puts "We celebrate on the [lindex $y 1]'th day of the [lindex $y 0]'th month\n"

set z [list puts "arg 2 is $y" ]
puts "A command resembles:"

foreach j $roles {
    puts "$j is item number $a in list roles"
    incr a
}
proc serverOpen {channel addr port} {
    global connected
    set connected 1
    fileevent $channel readable "readLine Server $channel"
    puts "OPENED"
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

proc client {server,connected} {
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

set connected 0
set server [socket -server serverOpen 33000]
#catch {socket -server serverOpen 33000} server
#vwait connected
#    after 100 update
#vwait didRead
#    after 100 update
#vwait out


