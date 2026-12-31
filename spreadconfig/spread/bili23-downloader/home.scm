;;; Bili23 Downloader Guix Home layer.

(define-module (spread bili23-downloader home)
  #:use-module (gnu home services)
  #:use-module (spread packages bili23-downloader)
  #:export (bili23-downloader-home-services))

(define (bili23-downloader-home-services)
  (list
   (simple-service 'spread-bili23-downloader-package
                   home-profile-service-type
                   (list bili23-downloader))))
