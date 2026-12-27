;;; fuzzel Wayland application launcher Guix Home layer.

(define-module (spread fuzzel home)
  #:use-module (gnu home services)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages xdisorg)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:use-module (spread files)
  #:use-module (spread theme)
  #:export (fuzzel-home-services))

(define (fuzzel-home-services)
  (list
   (simple-service 'spread-fuzzel-packages
                   home-profile-service-type
                   (list fuzzel))
   (simple-service 'spread-fuzzel-config
                   home-xdg-configuration-files-service-type
                   `(("fuzzel/fuzzel.ini"
                      ,(template-file
                        "fuzzel.ini"
                        "spread/fuzzel/fuzzel.ini.in"
                        (cons `("@setsid@" . ,(file-append util-linux "/bin/setsid"))
                              %theme-all-replacements)
                        #:allow-unused? #t))))))
