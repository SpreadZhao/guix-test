;;; Wayland session plumbing Guix Home layer: user D-Bus, PipeWire + WirePlumber,
;;; and XDG Desktop Portals.

(define-module (spread desktop home)
  #:use-module (gnu home services)
  #:use-module (gnu home services desktop)
  #:use-module (gnu home services sound)
  #:use-module (gnu packages freedesktop)
  #:use-module (gnu packages glib)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:export (desktop-home-services))

(define (desktop-home-services)
  (list
   (service home-dbus-service-type)
   (service home-pipewire-service-type)
   (simple-service 'spread-desktop-portals
                   home-profile-service-type
                   (list dbus
                         xdg-desktop-portal
                         xdg-desktop-portal-wlr
                         xdg-desktop-portal-gtk))
   (simple-service 'spread-xdg-portals-config
                   home-xdg-configuration-files-service-type
                   `(("xdg-desktop-portal/portals.conf"
                      ,(plain-file
                        "portals.conf"
                        "[preferred]
default=none
org.freedesktop.impl.portal.Screenshot=wlr
org.freedesktop.impl.portal.ScreenCast=wlr
"))))))
