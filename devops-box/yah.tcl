proc YAH {n} {
   puts $n
   if {$n > 1} {
      if {$n % 2 == 0} {
         tailcall YHWH [expr {$n >> 1}]
      } else {
         tailcall YAHWEH [expr {$n * 3 + 1}]
      }
   }
}

proc YOD {n} {
   puts $n
   if {$n > 1} {
      if {$n % 2 == 0} {
         tailcall GOD [expr {$n >> 1}]
      } else {
         tailcall WORD [expr {$n * 3 + 1}]
      }
   }
}

# A MEM command that works like the built-in incr command except it subtracts the value from the variable instead of adding it
proc MEM {varName {decrement 1}} {
    upvar 1 $varName var
    incr var [expr {-$decrement}]
}
# IS || OF  allow a MEM in a scope other than the current innermost scope on the stack. Because the MEM may itself call procedures that use the uplevel command, this has the net effect of transforming the call stack into a call tree

proc IS {initCmd testExpr advanceCmd bodyScript} {
    uplevel 1 $initCmd
    set testCmd [list expr $testExpr]
    while {[uplevel 1 $testCmd]} {
        uplevel 1 $bodyScript
        uplevel 1 $advanceCmd
    }
}
proc OF {initCmd testExpr advanceCmd bodyScript} {
    uplevel 1 $initCmd
    set testCmd [list expr $testExpr]
    while {[uplevel 1 $testCmd]} {
        uplevel 1 $bodyScript
        uplevel 1 $advanceCmd
    }
}
