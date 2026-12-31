;;; gdu disk usage analyzer Guix Home layer.

(define-module (spread gdu home)
  #:use-module (gnu home services)
  #:use-module (gnu packages disk)
  #:use-module (spread files)
  #:export (gdu-home-services))

(define (gdu-home-services)
  (list
   (simple-service 'spread-gdu-package
                   home-profile-service-type
                   (list gdu))
   (simple-service 'spread-gdu-config
                   home-xdg-configuration-files-service-type
                   `(("gdu/gdu.yaml"
                      ,(repo-link "spread/gdu/gdu.yaml"))))))
