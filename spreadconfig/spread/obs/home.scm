;;; OBS Studio Guix Home layer with PipeWire audio capture.

(define-module (spread obs home)
  #:use-module (gnu home services)
  #:use-module (gnu packages video)
  #:export (obs-home-services))

(define (obs-home-services)
  (list
   (simple-service 'spread-obs-packages
                   home-profile-service-type
                   (list obs
                         obs-pipewire-audio-capture))))
