;;; Direnv feature — Guix Home layer (pure dotfile -> repo-link).

(define-module (spread direnv home)
  #:use-module (gnu home services)
  #:use-module (gnu packages shellutils)
  #:use-module (gnu services)
  #:use-module (spread files)
  #:export (direnv-home-services))

(define (direnv-home-services)
  (list
   (simple-service 'spread-direnv-package
                   home-profile-service-type
                   (list direnv))
   (simple-service 'spread-direnv-config
                   home-xdg-configuration-files-service-type
                   `(("direnv/direnv.toml"
                      ,(repo-link "spread/direnv/direnv.toml"))
                     ("direnv/direnvrc"
                      ,(repo-link "spread/direnv/direnvrc"))))))
