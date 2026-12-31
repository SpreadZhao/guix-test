;;; Rnote handwritten note-taking Guix Home layer.

(define-module (spread rnote home)
  #:use-module (gnu home services)
  #:use-module (spread desktop home)
  #:use-module (spread packages rnote)
  #:export (rnote-home-services))

(define (rnote-home-services)
  (list
   (simple-service 'spread-rnote-package
                   home-profile-service-type
                   (list rnote))
   (simple-service 'spread-rnote-mimeapps
                   home-mimeapps-service-type
                   '(("application/rnote" . "com.github.flxzt.rnote.desktop")))))
