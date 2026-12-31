;;; LibreOffice suite Guix Home layer.

(define-module (spread libreoffice home)
  #:use-module (gnu home services)
  #:use-module (gnu packages libreoffice)
  #:export (libreoffice-home-services))

(define (libreoffice-home-services)
  (list
   (simple-service 'spread-libreoffice-package
                   home-profile-service-type
                   (list libreoffice))))
