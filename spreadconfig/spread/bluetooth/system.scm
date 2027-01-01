;;; BlueZ Bluetooth daemon Guix System layer.
;;; Sets Experimental and KernelExperimental (Guix's bluetooth-configuration
;;; lacks KernelExperimental) and installs bluez for bluetoothctl.

(define-module (spread bluetooth system)
  #:use-module (gnu packages linux)
  #:use-module (gnu services)
  #:use-module (gnu services base)
  #:use-module (gnu services dbus)
  #:use-module (gnu services shepherd)
  #:use-module (guix gexp)
  #:export (bluetooth-system-services))

(define %bluetooth-main-conf
  "[General]
Experimental = true
KernelExperimental = true

[Policy]
AutoEnable = true
")

(define (bluetooth-system-services)
  (list
   (simple-service 'spread-bluetooth-dbus
                   dbus-root-service-type
                   (list bluez))
   (simple-service 'spread-bluetooth-udev
                   udev-service-type
                   (list bluez))
   (simple-service 'spread-bluetooth-package
                   profile-service-type
                   (list bluez))
   (simple-service 'spread-bluetooth-config
                   etc-service-type
                   `(("bluetooth/main.conf"
                      ,(plain-file "bluetooth-main.conf"
                                   %bluetooth-main-conf))))
   (simple-service 'spread-bluetooth-shepherd
                   shepherd-root-service-type
                   (list
                    (shepherd-service
                      (provision '(bluetooth))
                      (requirement '(user-processes dbus-system udev))
                      (documentation "Run the bluetoothd daemon.")
                      (start #~(make-forkexec-constructor
                                (list #$(file-append bluez
                                                     "/libexec/bluetooth/bluetoothd"))))
                      (stop #~(make-kill-destructor)))))))
