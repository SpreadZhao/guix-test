;;; WeMeet (Tencent Meeting) Guix Home layer.

(define-module (spread wemeet home)
  #:use-module (gnu home services)
  #:use-module (spread desktop home)
  #:use-module (spread packages wemeet)
  #:export (wemeet-home-services))

(define (wemeet-home-services)
  (list
   (simple-service 'spread-wemeet-package
                   home-profile-service-type
                   (list wemeet))
   (simple-service 'spread-wemeet-mimeapps
                   home-mimeapps-service-type
                   '(("x-scheme-handler/wemeet" . "wemeetapp.desktop")))))
