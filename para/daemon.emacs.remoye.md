Example scripts for starting different instances of emacs server:

#!/bin/bash

export ESRVNAME=todo
emacs --daemon=$ESRVNAME
or

#!/bin/bash

export ESRVNAME=edit
emacs --daemon=$ESRVNAME
ps -ef | grep -i 'emacs --daemon'

Also see http://www.gnu.org/s/libtool/manual/emacs/Emacs-Server.html#Emacs-Server

set color choices in .emacs
Set your color choices in your .emacs file:

; set colors for my emacs server instances
(when (string-match "todo" server-name)
  (setq default-frame-alist
        (append default-frame-alist
                '((background-color . "#93DB80")
                  (cursor-color . "yellow")
                  )))
  ;; or set a color-theme, e.g., (color-theme-classic)
  )
(when (string-match "edit" server-name)
  (setq default-frame-alist
        (append default-frame-alist
                '((background-color . "yellow")
                  ;; (foreground-color . "black")
                  (cursor-color . "blue")
                  )))
  )
starting emacsclient
An example script for starting emacsclient (for different instances of emacs server):

#!/bin/bash

emacsclient -server-file edit -c "$@"
This allows you to pass any parameters to emacsclient, e.g., filenames, or even the ‘-t’ (or ‘-nw’) option (it will override the ‘-c’)

Another example:

#!/bin/bash

umask 0007 # you can set a different umask than your default for emcas session
cd ~/docs/todo/
emacsclient -server-file todo -c ~/docs/todo/work.org &
Also see: http://www.gnu.org/s/libtool/manual/emacs/emacsclient-Options.html#emacsclient-Options
