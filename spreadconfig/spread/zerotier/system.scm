;;; ZeroTier One system service and CLI package.

(define-module (spread zerotier system)
  #:use-module (gnu services)
  #:use-module (nongnu packages vpn)
  #:use-module (nongnu services vpn)
  #:export (zerotier-system-services))

(define (zerotier-system-services)
  (list
   (service zerotier-service-type)
   (simple-service 'spread-zerotier-package
                   profile-service-type
                   (list zerotier))))
