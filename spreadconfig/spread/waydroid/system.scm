;;; Waydroid system integration: /etc/gbinder.d/waydroid.conf, D-Bus service
;;; registration, LXC + Waydroid system packages, and waydroid-container service.
;;; Note: NixOS also adds `waydroid0' to firewall trustedInterfaces; add that
;;; rule if a blocking host firewall is enabled in Stage 5.

(define-module (spread waydroid system)
  #:use-module (gnu packages virtualization)
  #:use-module (gnu services)
  #:use-module (gnu services dbus)
  #:use-module (gnu services shepherd)
  #:use-module (guix gexp)
  #:use-module (spread packages waydroid)
  #:export (waydroid-system-services))

(define %waydroid-gbinder-conf
  "[Protocol]
/dev/binder = aidl2
/dev/vndbinder = aidl2
/dev/hwbinder = hidl

[ServiceManager]
/dev/binder = aidl2
/dev/vndbinder = aidl2
/dev/hwbinder = hidl
")

(define (waydroid-system-services)
  (list
   (simple-service 'spread-waydroid-gbinder-conf
                   etc-service-type
                   `(("gbinder.d/waydroid.conf"
                      ,(plain-file "waydroid.conf" %waydroid-gbinder-conf))))
   (simple-service 'spread-waydroid-dbus
                   dbus-root-service-type
                   (list waydroid))
   (simple-service 'spread-waydroid-packages
                   profile-service-type
                   (list waydroid lxc))
   (simple-service 'spread-waydroid-dirs
                   activation-service-type
                   #~(begin
                       (use-modules (guix build utils))
                       ;; dnsmasq stores bridge leases in /var/lib/misc.
                       (mkdir-p "/var/lib/misc")))
   (simple-service 'spread-waydroid-container
                   shepherd-root-service-type
                   (list
                    (shepherd-service
                      (provision '(waydroid-container))
                      (documentation "Waydroid Android container daemon.")
                      (requirement '(dbus-system networking))
                      ;; Start on demand once `sudo waydroid init` has created
                      ;; /var/lib/waydroid/waydroid.cfg (or via D-Bus activation).
                      (auto-start? #f)
                      (respawn? #f)
                      (start #~(make-forkexec-constructor
                                (list #$(file-append waydroid "/bin/waydroid")
                                      "container" "start")
                                #:log-file "/var/log/waydroid-container.log"))
                      (stop #~(make-kill-destructor)))))))
