;;; LACT GPU control daemon Guix System layer.

(define-module (spread lact system)
  #:use-module (gnu packages pciutils)
  #:use-module (gnu services)
  #:use-module (gnu services dbus)
  #:use-module (gnu services shepherd)
  #:use-module (guix gexp)
  #:use-module (spread packages lact)
  #:export (lact-system-services))

(define (lact-system-services)
  (list
   (simple-service 'spread-lact-package
                   profile-service-type
                   (list lact))
   (simple-service 'spread-lact-polkit
                   polkit-service-type
                   (list lact))
   ;; LACT reads /usr/share/hwdata/pci.ids directly for PCI vendor/device names.
   (simple-service 'spread-lact-pci-ids
                   special-files-service-type
                   `(("/usr/share/hwdata/pci.ids"
                      ,(file-append hwdata "/share/hwdata/pci.ids"))))
   (simple-service 'spread-lact-shepherd
                   shepherd-root-service-type
                   (list
                    (shepherd-service
                      (provision '(lactd))
                      (requirement '(user-processes dbus-system udev))
                      (documentation "Run the LACT GPU control daemon.")
                      (start
                       #~(make-forkexec-constructor
                          (list #$(file-append lact "/bin/lact") "daemon")
                          #:log-file "/var/log/lactd.log"))
                      (stop #~(make-kill-destructor)))))))
