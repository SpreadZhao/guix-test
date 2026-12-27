;;; swappy Wayland screenshot annotation editor Guix Home layer.

(define-module (spread swappy home)
  #:use-module (gnu home services)
  #:use-module (gnu packages image)
  #:use-module (gnu services)
  #:use-module (spread files)
  #:use-module (spread theme)
  #:export (swappy-home-services))

(define (swappy-home-services)
  (list
   (simple-service 'spread-swappy-package
                   home-profile-service-type
                   (list swappy))
   (simple-service 'spread-swappy-config
                   home-xdg-configuration-files-service-type
                   `(("swappy/config"
                      ,(template-file
                        "swappy-config"
                        "spread/swappy/config.in"
                        %theme-all-replacements
                        #:allow-unused? #t))))))
