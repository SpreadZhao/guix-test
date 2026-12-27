;;; Sway Wayland session registration Guix System layer.
;;; Exposes /run/current-system/profile/share/wayland-sessions/sway.desktop
;;; for tuigreet session discovery.

(define-module (spread sway system)
  #:use-module (gnu services)
  #:use-module (guix build-system trivial)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (sway-wayland-session-package
            sway-system-services))

(define sway-wayland-session-package
  (package
    (name "sway-wayland-session")
    (version "0.1")
    (source #f)
    (build-system trivial-build-system)
    (arguments
     (list
      #:modules '((guix build utils))
      #:builder
      #~(begin
          (use-modules (guix build utils))
          (let ((dir (string-append #$output "/share/wayland-sessions")))
            (mkdir-p dir)
            (call-with-output-file (string-append dir "/sway.desktop")
              (lambda (port)
                (display
                 "[Desktop Entry]
Name=sway
Comment=Tiling Wayland compositor
Exec=sway-session
Type=Application
DesktopNames=sway
"
                 port)))))))
    (home-page "https://swaywm.org")
    (synopsis "Wayland session entry for Sway")
    (description "Installs sway.desktop for greetd/tuigreet session discovery.")
    (license license:expat)))

(define (sway-system-services)
  (list
   (simple-service 'spread-sway-session-entry
                   profile-service-type
                   (list sway-wayland-session-package))))
