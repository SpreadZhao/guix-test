;;; Telegram Desktop Guix Home layer.

(define-module (spread telegram home)
  #:use-module (gnu home services)
  #:use-module (gnu packages telegram)
  #:use-module (spread desktop home)
  #:export (telegram-home-services))

(define (telegram-home-services)
  (list
   (simple-service 'spread-telegram-package
                   home-profile-service-type
                   (list telegram-desktop))
   (simple-service 'spread-telegram-mimeapps
                   home-mimeapps-service-type
                   '(("x-scheme-handler/tg" . "org.telegram.desktop.desktop")
                     ("x-scheme-handler/tonsite" . "org.telegram.desktop.desktop")))))
