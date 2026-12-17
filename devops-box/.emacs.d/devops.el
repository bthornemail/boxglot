;;; -*- lexical-binding: t -*-

(setq shell-file-name "/data/data/com.termux/files/usr/bin/bash")

(when (string-equal system-type "android")
  ;; Add Termux binaries to PATH environment
  (let ((termuxpath "/data/data/com.termux/files/usr/bin"))
    (setenv "PATH" (concat (getenv "PATH") ":" termuxpath))
    (setq exec-path (append exec-path (list termuxpath)))))

(when (string-equal system-type "android")
  (setq tls-program '("gnutls-cli -p %p %h"
		      "gnutls-cli -p %p %h --protocols ssl3"
					;"openssl s_client -connect %h:%p -no_ssl2 -ign_eof"
		      )))

(with-eval-after-load 'tramp
  (add-to-list 'tramp-remote-path "/data/data/com.termux/files/usr/bin")
  (add-to-list 'tramp-remote-path 'tramp-own-remote-path))

'(package-archives
  '(("gnu" . "https://elpa.gnu.org/packages/")
    ("melpa-stable" . "https://stable.melpa.org/packages/")
    ("melpa" . "https://melpa.org/packages/")))
'(package-selected-packages
  '(devops use-package)))

(use-package company :ensure t)

(use-package devops
  :ensure t
  :custom
  (devops-enable-session-async t)    ; async sessions (recommended), see below
  :config
  (devops-mode 1)
  (require 'devops-lob)               ; load a project's tools.org
  (devops-lob-mode 1)
  (require 'devops-drift))            ; M-x devops-drift

(org-babel-do-load-languages
 'org-babel-load-languages
 '((emacs-lisp . nil)
   (bitfield . t)
   (R . t)))


;; Fix SSL connection for F-Droid version of Emacs.
;;
;; Android port is builded without gnutls support and uses 'gnutls-cli' command.
;; 'gnutls' command line must be installed in Termux.
;; This removes '%t' (filepath with trused certificates) from original command line, as it causes the error.
;; "--x509cafile /data/data/com.termux/files/usr/etc/tls/cert.pem' was also not working".
;; 'openssl' is not working at all.


;; (with-eval-after-load 'tramp
;;   (setq tramp-ssh-controlmaster-options
;;         (concat "-o ControlPath=" (getenv "TMPDIR") "ControlPath ~/.ssh/%C" ;;"/tramp.%%r@%%h:%%p "
;;                 "-o ControlMaster=auto -o ControlPersist=5m")))

