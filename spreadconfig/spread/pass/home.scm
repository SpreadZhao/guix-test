;;; Password Store (`pass') Guix Home layer.
;;; Desktop helpers (`pmenu' and desktop entry) are deferred to Stage 3.

(define-module (spread pass home)
  #:use-module (gnu home services)
  #:use-module (gnu packages password-utils)
  #:use-module (gnu services)
  #:export (pass-home-services))

(define (pass-home-services)
  (list
   (simple-service 'spread-pass-package
                   home-profile-service-type
                   (list password-store))
   (simple-service 'spread-pass-env-vars
                   home-environment-variables-service-type
                   '(("PASSWORD_STORE_DIR" . "$HOME/.password-store")))))
