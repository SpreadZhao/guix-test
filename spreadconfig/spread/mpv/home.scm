;;; mpv media player Guix Home layer.

(define-module (spread mpv home)
  #:use-module (gnu home services)
  #:use-module (gnu packages video)
  #:use-module (spread desktop home)
  #:export (mpv-home-services))

(define (mpv-home-services)
  (list
   (simple-service 'spread-mpv-package
                   home-profile-service-type
                   (list mpv))
   (simple-service 'spread-mpv-mimeapps
                   home-mimeapps-service-type
                   '(("video/matroska" . "mpv.desktop")))))
