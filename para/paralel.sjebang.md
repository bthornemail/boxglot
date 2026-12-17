#!/usr/bin/parallel --shebang-wrap /bin/bash

Shebang
Input data and parallel command in the same file
GNU parallel is often called as this:

cat input_file | parallel command
With --shebang the input_file and parallel can be combined into the same script.

UNIX shell scripts start with a shebang line like this:

#!/bin/bash
GNU parallel can do that, too. With --shebang the arguments can be listed in the file. The parallel command is the first line of the script:

#!/usr/bin/parallel --shebang -r echo

foo
bar
baz
Output (the order may be different):

foo
bar
baz
Parallelizing existing scripts
GNU parallel is often called as this:

cat input_file | parallel command
parallel command ::: foo bar
If command is a script, parallel can be combined into a single file so this will run the script in parallel:

cat input_file | command
command foo bar
This perl script perl_echo works like echo:

#!/usr/bin/perl

print "@ARGV\n"
It can be called as this:

parallel perl_echo ::: foo bar
By changing the #!-line it can be run in parallel:

#!/usr/bin/parallel --shebang-wrap /usr/bin/perl

print "@ARGV\n"
Thus this will work:

perl_echo foo bar
Output (the order may be different):

foo
bar
This technique can be used for:

Perl:

#!/usr/bin/parallel --shebang-wrap /usr/bin/perl

Bash/sh/zsh/Korn shell:

#!/usr/bin/parallel --shebang-wrap /bin/bash

echo Arguments "$@"

Common LISP:

#!/usr/bin/parallel --shebang-wrap /usr/bin/clisp

(format t "~&~S~&" 'Arguments)
(format t "~&~S~&" *args*)

Node.js:

#!/usr/bin/parallel --shebang-wrap /usr/bin/node

var myArgs = process.argv.slice(2);
console.log('Arguments ', myArgs);

Semaphore
GNU parallel can work as a counting semaphore. This is slower and less efficient than its normal mode.

A counting semaphore is like a row of toilets. People needing a toilet can use any toilet, but if there are more people than toilets, they will have to wait for one of the toilets to become available.

An alias for parallel --semaphore is sem.

sem will follow a person to the toilets, wait until a toilet is available, leave the person in the toilet and exit.

sem --fg will follow a person to the toilets, wait until a toilet is available, stay with the person in the toilet and exit when the person exits.

sem --wait will wait for all persons to leave the toilets.

sem does not have a queue discipline, so the next person is chosen randomly.

-j sets the number of toilets.

Mutex
The default is to have only one toilet (this is called a mutex). The program is started in the background and sem exits immediately. Use --wait to wait for all sems to finish:

sem 'sleep 1; echo The first finished' &&
  echo The first is now running in the background &&
  sem 'sleep 1; echo The second finished' &&
  echo The second is now running in the background
sem --wait
Output:

The first is now running in the background
The first finished
The second is now running in the background
The second finished
The command can be run in the foreground with --fg, which will only exit when the command completes:

sem --fg 'sleep 1; echo The first finished' &&
  echo The first finished running in the foreground &&
  sem --fg 'sleep 1; echo The second finished' &&
  echo The second finished running in the foreground
sem --wait
The difference between this and just running the command, is that a mutex is set, so if other sems were running in the background only one would run at a time.

To control which semaphore is used, use --semaphorename/--id. Run this in one terminal:

sem --id my_id -u 'echo First started; sleep 10; echo First done'
and simultaneously this in another terminal:

sem --id my_id -u 'echo Second started; sleep 10; echo Second done'
Note how the second will only be started when the first has finished.

Counting semaphore
A mutex is like having a single toilet: When it is in use everyone else will have to wait. A counting semaphore is like having multiple toilets: Several people can use the toilets, but when they all are in use, everyone else will have to wait.

sem can emulate a counting semaphore. Use --jobs to set the number of toilets like this:

sem --jobs 3 --id my_id -u 'echo Start 1; sleep 5; echo 1 done' &&
sem --jobs 3 --id my_id -u 'echo Start 2; sleep 6; echo 2 done' &&
sem --jobs 3 --id my_id -u 'echo Start 3; sleep 7; echo 3 done' &&
sem --jobs 3 --id my_id -u 'echo Start 4; sleep 8; echo 4 done' &&
sem --wait --id my_id
Output:

Start 1
Start 2
Start 3
1 done
Start 4
2 done
3 done
4 done
Timeout
With --semaphoretimeout you can force running the command anyway after a period (positive number) or give up (negative number):

sem --id foo -u 'echo Slow started; sleep 5; echo Slow ended' &&
sem --id foo --semaphoretimeout 1 'echo Forced running after 1 sec' &&
sem --id foo --semaphoretimeout -2 'echo Give up after 2 secs'
sem --id foo --wait
Output:

Slow started
parallel: Warning: Semaphore timed out. Stealing the semaphore.
Forced running after 1 sec
parallel: Warning: Semaphore timed out. Exiting.
Slow ended
Note how the 'Give up' was not run
