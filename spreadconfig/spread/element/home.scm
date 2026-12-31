;;; Element Desktop Matrix client Guix Home layer.

(define-module (spread element home)
  #:use-module (gnu home services)
  #:use-module (nongnu packages messaging)
  #:use-module (spread desktop home)
  #:export (element-home-services))

(define (element-home-services)
  (list
   (simple-service 'spread-element-package
                   home-profile-service-type
                   (list element-desktop))
   (simple-service 'spread-element-mimeapps
                   home-mimeapps-service-type
                   '(("x-scheme-handler/element" . "element-desktop.desktop")
                     ("x-scheme-handler/io.element.desktop" . "element-desktop.desktop")))))
