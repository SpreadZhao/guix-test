;;; swaylock Guix Home layer (PAM entry lives in spread/swaylock/system.scm).

(define-module (spread swaylock home)
  #:use-module (gnu home services)
  #:use-module (gnu packages window-management)
  #:use-module (gnu services)
  #:use-module (spread files)
  #:use-module (spread theme)
  #:export (swaylock-home-services))

(define (swaylock-home-services)
  (list
   (simple-service 'spread-swaylock-package
                   home-profile-service-type
                   (list swaylock))
   (simple-service 'spread-swaylock-config
                   home-xdg-configuration-files-service-type
                   `(("swaylock/config"
                      ,(template-file
                        "swaylock-config"
                        "spread/swaylock/config.in"
                        %theme-all-replacements
                        #:allow-unused? #t))))))
