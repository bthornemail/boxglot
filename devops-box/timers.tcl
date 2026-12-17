Repeating timers
Tcl has no interval timer that repeats by itself. The idiomatic way to repeat is to have the callback register itself again, usually with the same delay. The next tick is measured from the end of the current callback, so the period is the delay plus the work done, and the drift adds up in a long run. For a clock that must stay on the second, compute the delay from the current time instead.

repeat_timer.tcl
set ticks 0

proc tick {} {
    global ticks
    incr ticks
    puts "tick $ticks"
    if {$ticks < 4} {
        after 100 tick
    } else {
        set ::done 1
    }
}

after 100 tick
vwait done
puts "stopped after $ticks ticks"
The procedure increments a global counter, prints it, and schedules the next call while the counter is below four. On the fourth call it sets done in the global namespace, which releases the vwait. The counter is a global because the callback runs at global level and a local variable would not survive between calls. Replacing after 100 tick with after 100 [list tick $someValue] passes state forward without globals.

$ tclsh repeat_timer.tcl
tick 1
tick 2
tick 3
tick 4
stopped after 4 ticks

---

Non-blocking channels with fconfigure and fileevent
Reading from a pipe or a socket normally blocks until data arrives, which would stop the loop and every other callback. fconfigure can switch a channel to non-blocking mode, and fileevent then registers a script that the loop runs whenever the channel becomes readable. Inside the callback, gets returns -1 both when no complete line is available and at end of file, so the handler checks eof to tell the two cases apart.

fileevent_demo.tcl
set ch [open {|sh -c "for i in 1 2 3; do echo line $i; sleep 0.1; done"} r]
fconfigure $ch -blocking 0 -buffering line

proc on_readable {ch} {
    if {[gets $ch line] >= 0} {
        puts "got: $line"
    } elseif {[eof $ch]} {
        fileevent $ch readable {}
        close $ch
        set ::finished 1
    }
}

fileevent $ch readable [list on_readable $ch]
vwait finished
puts "channel closed"
The channel comes from a shell loop that prints a line every tenth of a second, so the data really arrives in pieces; the processes article explains the pipe form in more detail. Non-blocking mode makes gets return immediately. Each readable event produces one line, and at the end the handler removes itself with an empty script, closes the channel and sets the flag, so the loop has no reason to call it again.

$ tclsh fileevent_demo.tcl
got: line 1
got: line 2
got: line 3
channel closed

A progress and status example
The pieces combine into the kind of program that shows progress during a long job. Each step is one callback; when it finishes it prints its status and schedules the next step, so the loop stays free between steps. A real application would do the work inside the callback instead of just printing its name, but the structure is the same.

progress_demo.tcl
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
        after 120 advance
    } else {
        set ::done 1
    }
}

puts "starting $total steps"
after 120 advance
vwait done
puts "all $total steps finished"
The procedure reads the current step from a list, advances the index and computes an integer percentage. format %3d%% pads the number to three columns and prints a literal percent sign, so the lines stay aligned as the number grows from 25 to 100. The callback reschedules itself until the list is exhausted, then sets done and lets vwait return. Because the work is broken into short callbacks, a window or a socket could be served between any two steps.

$ tclsh progress_demo.tcl
starting 4 steps
 25%  download
 50%  unpack
 75%  verify
100%  install
all 4 steps finished
Source
