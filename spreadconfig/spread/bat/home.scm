;;; Bat feature — Guix Home layer (pure dotfile -> repo-link).

(define-module (spread bat home)
  #:use-module (gnu home services)
  #:use-module (gnu packages rust-apps)
  #:use-module (gnu services)
  #:use-module (spread files)
  #:export (bat-home-services))

(define (bat-home-services)
  (list
   (simple-service 'spread-bat-package
                   home-profile-service-type
                   (list bat))
   (simple-service 'spread-bat-config
                   home-xdg-configuration-files-service-type
                   `(("bat/config" ,(repo-link "spread/bat/config"))))))
