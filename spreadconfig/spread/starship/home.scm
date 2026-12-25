;;; Starship prompt feature — Guix Home layer (theme template -> store).

(define-module (spread starship home)
  #:use-module (gnu home services)
  #:use-module (gnu packages shellutils)
  #:use-module (gnu services)
  #:use-module (spread files)
  #:use-module (spread theme)
  #:export (starship-home-services))

(define (starship-home-services)
  (list
   (simple-service 'spread-starship-package
                   home-profile-service-type
                   (list starship))
   (simple-service 'spread-starship-config
                   home-xdg-configuration-files-service-type
                   `(("starship.toml"
                      ,(template-file "starship.toml"
                                      "spread/starship/starship.toml"
                                      %theme-replacements))))))
