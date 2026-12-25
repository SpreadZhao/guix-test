;;; Lf file manager feature — Guix Home layer (pure dotfiles -> repo-link).

(define-module (spread lf home)
  #:use-module (gnu home services)
  #:use-module (gnu packages disk)
  #:use-module (gnu services)
  #:use-module (spread files)
  #:export (lf-home-services))

(define (lf-home-services)
  (list
   (simple-service 'spread-lf-package
                   home-profile-service-type
                   (list lf))
   (simple-service 'spread-lf-config
                   home-xdg-configuration-files-service-type
                   `(("lf/lfrc"   ,(repo-link "spread/lf/lfrc"))
                     ("lf/colors" ,(repo-link "spread/lf/colors"))
                     ("lf/icons"  ,(repo-link "spread/lf/icons"))))))
