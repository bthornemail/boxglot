;;; -*- lexical-binding: t -*-
(custom-set-variables
 ;; custom-set-variables was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 '(package-archives
   '(("gnu" . "https://elpa.gnu.org/packages/")
     ("nongnu" . "https://elpa.nongnu.org/nongnu/")
     ("melpa-stable" . "https://stable.melpa.org/packages/")
     ("melpa" . "https://melpa.org/packages/")))
 '(package-selected-packages
   '(0xc 2bit ascii-table base32 bind-key bitpack bluetooth bnf-mode
	 buttons char-menu charmap chroma colormaps company cue-mode
	 devops dts-mode dynamic-graphs eglot eglot-inactive-regions
	 eglot-typescript-preset eide emms erlang ert-async flycheck
	 flycheck-eglot graphviz-dot-mode haskell-mode http-server
	 ibrowse ipcalc markdown-mode md-ts-mode mqtt-mode nginx-mode
	 nodejs-repl ob-async ob-base64 ob-browser ob-http
	 ob-translate ob-ts-node ob-typescript ob-uart obsidian org-ac
	 plan9-theme prettier python python-mode rubik ssh-agency
	 ssh-config-mode ssh-tunnels stream svg svg-lib svg-tag-mode
	 tide treesit-fold typescript-mode uimage uniline unipoint
	 use-package verilog-mode vm watch-buffer web-search
	 web-server webkit-color-picker websocket)))
(custom-set-faces
 ;; custom-set-faces was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 )
(use-package tide :ensure t)

(use-package company :ensure t)

(use-package flycheck :ensure t)



(defun setup-tide-mode ()

  (interactive)

  (tide-setup)

  (flycheck-mode +1)

  (setq flycheck-check-syntax-automatically '(save mode-enabled))

  (eldoc-mode +1)

  (tide-hl-identifier-mode +1)

  ;; company is an optional dependency. You have to

  ;; install it separately via package-install

  ;; `M-x package-install [ret] company`

  (company-mode +1))



;; aligns annotation to the right hand side

(setq company-tooltip-align-annotations t)



;; formats the buffer before saving

(add-hook 'before-save-hook 'tide-format-before-save)


;; /ssh:u0_a123@192.168.1.50#8022:/data/data/com.termux/files/home/
(add-hook 'typescript-mode-hook #'setup-tide-mode)
(setq shell-file-name "/data/data/com.termux/files/usr/bin/bash")
(with-eval-after-load 'tramp
  (add-to-list 'tramp-remote-path "/data/data/com.termux/files/usr/bin")
  (add-to-list 'tramp-remote-path 'tramp-own-remote-path))

;; Fix SSL connection for F-Droid version of Emacs.
;;
;; Android port is builded without gnutls support and uses 'gnutls-cli' command.
;; 'gnutls' command line must be installed in Termux.
;; This removes '%t' (filepath with trused certificates) from original command line, as it causes the error.
;; "--x509cafile /data/data/com.termux/files/usr/etc/tls/cert.pem' was also not working".
;; 'openssl' is not working at all.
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

(with-eval-after-load 'tramp
  (setq tramp-ssh-controlmaster-options
        (concat "-o ControlPath=" (getenv "TMPDIR") "ControlPath ~/.ssh/%C" ;;"/tramp.%%r@%%h:%%p "
                "-o ControlMaster=auto -o ControlPersist=5m")))

(org-babel-do-load-languages
 'org-babel-load-languages
 '((emacs-lisp . nil)
   (bitfield . t)
   (R . t)))

;; This will enable flyspell-mode for text-mode and any modes that are derived from text-mode such as log-edit-mode and change-log-mode.
(dolist (hook '(text-mode-hook))
  (add-hook hook (lambda () (flyspell-mode 1))))
;; to disable flyspell-mode for the two modes mentioned above
(dolist (hook '(change-log-mode-hook log-edit-mode-hook))
  (add-hook hook (lambda () (flyspell-mode -1))))
(put 'scroll-left 'disabled nil)
