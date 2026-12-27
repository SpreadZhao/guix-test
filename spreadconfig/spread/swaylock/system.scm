;;; swaylock PAM Guix System layer.
;;; Provides the /etc/pam.d/swaylock service without making swaylock setuid.

(define-module (spread swaylock system)
  #:use-module (gnu packages window-management)
  #:use-module (gnu services)
  #:use-module (gnu services xorg)
  #:use-module (guix gexp)
  #:export (swaylock-system-services))

(define (swaylock-system-services)
  (list
   (service screen-locker-service-type
            (screen-locker-configuration
              (name "swaylock")
              (program (file-append swaylock "/bin/swaylock"))
              (using-pam? #t)
              (using-setuid? #f)))))
