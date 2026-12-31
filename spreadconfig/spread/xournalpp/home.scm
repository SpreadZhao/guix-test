;;; Xournal++ handwriting note-taker Guix Home layer.

(define-module (spread xournalpp home)
  #:use-module (gnu home services)
  #:use-module (gnu packages pdf)
  #:use-module (guix gexp)
  #:use-module (spread desktop home)
  #:use-module (spread files)
  #:export (xournalpp-home-services))

(define %laser-pointer-plugin-ini
  "[about]
author=SpreadZhao
description=Adds a keyboard shortcut for the built-in laser pointer.
version=1.0.0

[default]
enabled=true

[plugin]
mainfile=main.lua
")

(define (xournalpp-home-services)
  (list
   (simple-service 'spread-xournalpp-package
                   home-profile-service-type
                   (list xournalpp))
   (simple-service 'spread-xournalpp-plugin
                   home-xdg-configuration-files-service-type
                   `(("xournalpp/plugins/LaserPointerShortcut/plugin.ini"
                      ,(plain-file "LaserPointerShortcut-plugin.ini"
                                   %laser-pointer-plugin-ini))
                     ("xournalpp/plugins/LaserPointerShortcut/main.lua"
                      ,(repo-link
                        "spread/xournalpp/LaserPointerShortcut/main.lua"))))
   (simple-service 'spread-xournalpp-mimeapps
                   home-mimeapps-service-type
                   '(("application/x-xoj"
                      . "com.github.xournalpp.xournalpp.desktop")
                     ("application/x-xojpp"
                      . "com.github.xournalpp.xournalpp.desktop")
                     ("application/x-xopp"
                      . "com.github.xournalpp.xournalpp.desktop")
                     ("application/x-xopt"
                      . "com.github.xournalpp.xournalpp.desktop")))))
