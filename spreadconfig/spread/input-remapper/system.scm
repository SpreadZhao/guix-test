;;; input-remapper D-Bus, Polkit, udev, and root daemon Guix System layer.

(define-module (spread input-remapper system)
  #:use-module (gnu services)
  #:use-module (gnu services base)
  #:use-module (gnu services dbus)
  #:use-module (gnu services shepherd)
  #:use-module (guix gexp)
  #:use-module (spread packages input-remapper)
  #:export (input-remapper-system-services))

(define (input-remapper-system-services)
  (list
   (simple-service 'spread-input-remapper-package
                   profile-service-type
                   (list input-remapper))
   (simple-service 'spread-input-remapper-dbus
                   dbus-root-service-type
                   (list input-remapper))
   (simple-service 'spread-input-remapper-polkit
                   polkit-service-type
                   (list input-remapper))
   (simple-service 'spread-input-remapper-udev
                   udev-service-type
                   (list input-remapper))
   (simple-service 'spread-input-remapper-shepherd
                   shepherd-root-service-type
                   (list
                    (shepherd-service
                      (provision '(input-remapper))
                      (requirement '(user-processes dbus-system udev))
                      (documentation "Run the input-remapper D-Bus remapping daemon.")
                      (start
                       #~(make-forkexec-constructor
                          (list #$(file-append input-remapper
                                               "/bin/input-remapper-service"))
                          #:log-file "/var/log/input-remapper.log"))
                      (stop #~(make-kill-destructor)))))))
