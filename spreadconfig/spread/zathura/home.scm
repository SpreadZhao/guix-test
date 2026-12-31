;;; Zathura PDF viewer Guix Home layer (MuPDF backend + themed config).

(define-module (spread zathura home)
  #:use-module (gnu home services)
  #:use-module (gnu packages pdf)
  #:use-module (spread desktop home)
  #:use-module (spread files)
  #:use-module (spread theme)
  #:export (zathura-home-services))

(define (zathura-home-services)
  (list
   (simple-service 'spread-zathura-packages
                   home-profile-service-type
                   (list zathura
                         zathura-pdf-mupdf))
   (simple-service 'spread-zathura-config
                   home-xdg-configuration-files-service-type
                   `(("zathura/zathurarc"
                      ,(template-file
                        "zathurarc"
                        "spread/zathura/zathurarc"
                        %theme-all-replacements
                        #:allow-unused? #t))))
   (simple-service 'spread-zathura-mimeapps
                   home-mimeapps-service-type
                   '(("application/pdf" . "org.pwmt.zathura.desktop")))))
