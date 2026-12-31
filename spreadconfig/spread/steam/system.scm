;;; Steam controller and VR device udev rules.

(define-module (spread steam system)
  #:use-module (gnu packages games)
  #:use-module (gnu services base)
  #:export (steam-system-services))

(define (steam-system-services)
  (list
   (udev-rules-service 'steam-devices steam-devices-udev-rules)))
