;;; Btop feature — Guix Home layer (pure dotfile -> repo-link).

(define-module (spread btop home)
  #:use-module (gnu home services)
  #:use-module (gnu packages admin)
  #:use-module (gnu services)
  #:use-module (spread files)
  #:export (btop-home-services))

(define (btop-home-services)
  (list
   (simple-service 'spread-btop-package
                   home-profile-service-type
                   (list btop))
   (simple-service 'spread-btop-config
                   home-xdg-configuration-files-service-type
                   `(("btop/btop.conf" ,(repo-link "spread/btop/btop.conf"))))))
