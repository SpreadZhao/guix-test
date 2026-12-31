;;; Obsidian knowledge base Guix Home layer (Nonguix package).

(define-module (spread obsidian home)
  #:use-module (gnu home services)
  #:use-module (nongnu packages productivity)
  #:use-module (spread desktop home)
  #:export (obsidian-home-services))

(define (obsidian-home-services)
  (list
   (simple-service 'spread-obsidian-package
                   home-profile-service-type
                   (list obsidian))
   (simple-service 'spread-obsidian-mimeapps
                   home-mimeapps-service-type
                   '(("x-scheme-handler/obsidian" . "obsidian.desktop")))))
