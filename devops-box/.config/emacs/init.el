;;; -*- lexical-binding: t -*-

(setq inhibit-startup-buffer-menu to t)
(setq package-archives
  '(("gnu" . "https://elpa.gnu.org/packages/")
    ("melpa-stable" . "https://stable.melpa.org/packages/")
    ("melpa" . "https://melpa.org/packages/")))
(setq package-selected-packages
  '(use-package)))

(setq shell-file-name "/data/data/com.termux/files/usr/bin/bash")
(with-eval-after-load 'tramp
  (add-to-list 'tramp-remote-path "/data/data/com.termux/files/usr/bin")
  (add-to-list 'tramp-remote-path 'tramp-own-remote-path))

(when (string-equal system-type "android")
  (setq tls-program '("gnutls-cli -p %p %h"
		      "gnutls-cli -p %p %h --protocols ssl3"
					;"openssl s_client -connect %h:%p -no_ssl2 -ign_eof"
		      )))

(when (string-equal system-type "android")
  ;; Add Termux binaries to PATH environment
  (let ((termuxpath "/data/data/com.termux/files/usr/bin"))
    (setenv "PATH" (concat (getenv "PATH") ":" termuxpath))
    (setq exec-path (append exec-path (list termuxpath)))))

;; (with-eval-after-load 'tramp
;;   (setq tramp-ssh-controlmaster-options
;;         (concat "-o ControlPath=" (getenv "TMPDIR") "ControlPath ~/.ssh/%C" ;;"/tramp.%%r@%%h:%%p "
;;                 "-o ControlMaster=auto -o ControlPersist=5m")))

(org-babel-do-load-languages
 'org-babel-load-languages
 '((emacs-lisp . t)
   (shell . t)
   (awk . t)
   (c . t)))
