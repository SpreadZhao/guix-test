;;; Sway compositor, i3status-rust, sworkstyle, xwayland-satellite, and session
;;; Shepherd services.

(define-module (spread sway home)
  #:use-module (gnu home services)
  #:use-module (gnu home services shepherd)
  #:use-module (gnu packages gnome)
  #:use-module (gnu packages rust-apps)
  #:use-module (gnu packages web)
  #:use-module (gnu packages window-management)
  #:use-module (gnu packages xorg)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:use-module (spread files)
  #:use-module (spread packages sworkstyle)
  #:export (sway-home-services))

(define %toggle-monitor-desktop
  (plain-file
   "toggle_monitor.desktop"
   (string-append
    "[Desktop Entry]\n"
    "Name=Toggle Monitor\n"
    "Comment=Enable or disable a connected display\n"
    "Exec=" %repo-runtime-dir "/spread/sway/scripts/toggle_output.sh\n"
    "Type=Application\n")))

(define (sway-home-services)
  (list
   (simple-service 'spread-sway-packages
                   home-profile-service-type
                   (list sway
                         i3status-rust
                         sworkstyle
                         xwayland-satellite
                         jq
                         adwaita-icon-theme))
   (simple-service 'spread-sway-cursor-env
                   home-environment-variables-service-type
                   '(("XCURSOR_THEME" . "Adwaita")
                     ("XCURSOR_SIZE" . "36")))
   (simple-service 'spread-sway-config
                   home-xdg-configuration-files-service-type
                   `(("sway/config" ,(repo-link "spread/sway/config"))
                     ("sway/host.conf" ,(repo-link "spread/sway/host.conf"))
                     ("i3status-rust/config.toml"
                      ,(repo-link "spread/sway/i3status-rust.toml"))
                     ("sworkstyle/config.toml"
                      ,(repo-link "spread/sway/sworkstyle.toml"))))
   (simple-service 'spread-sway-files
                   home-files-service-type
                   `((".local/bin/sway-session"
                      ,(repo-link "spread/sway/scripts/sway-session.sh"))
                     (".local/share/applications/toggle_monitor.desktop"
                      ,%toggle-monitor-desktop)))
   (simple-service 'spread-sway-shepherd
                   home-shepherd-service-type
                   (list
                    ;; Coordination service for an active Sway session.
                    ;; Stopping it stops dependent graphical services.
                    (shepherd-service
                      (provision '(sway-session))
                      (requirement '(dbus))
                      (auto-start? #f)
                      (documentation
                       "Import active Sway session environment into user Shepherd.")
                      (start
                       #~(lambda* (#:optional wayland-display x11-display swaysock)
                           (define (non-empty? value)
                             (and (string? value) (not (string-null? value))))
                           (if (non-empty? wayland-display)
                               (begin
                                 (setenv "WAYLAND_DISPLAY" wayland-display)
                                 (if (non-empty? x11-display)
                                     (setenv "DISPLAY" x11-display)
                                     (unsetenv "DISPLAY"))
                                 (if (non-empty? swaysock)
                                     (setenv "SWAYSOCK" swaysock)
                                     (unsetenv "SWAYSOCK"))
                                 (setenv "XDG_CURRENT_DESKTOP" "sway")
                                 (setenv "XDG_SESSION_TYPE" "wayland")
                                 (setenv "XDG_SESSION_DESKTOP" "sway")
                                 (list (getenv "WAYLAND_DISPLAY")
                                       (getenv "DISPLAY")
                                       (getenv "SWAYSOCK")))
                               #f)))
                      (stop
                       #~(lambda _
                           (unsetenv "WAYLAND_DISPLAY")
                           (unsetenv "DISPLAY")
                           (unsetenv "SWAYSOCK")
                           (unsetenv "XDG_CURRENT_DESKTOP")
                           (unsetenv "XDG_SESSION_TYPE")
                           (unsetenv "XDG_SESSION_DESKTOP")
                           #f)))
                    ;; Do not respawn when the compositor closes WAYLAND_DISPLAY.
                    (shepherd-service
                      (provision '(xwayland-satellite))
                      (requirement '(dbus sway-session))
                      (auto-start? #f)
                      (respawn? #f)
                      (modules '((shepherd support)))
                      (documentation
                       "Run xwayland-satellite on display :0 for X11 clients.")
                      (start
                       #~(lambda _
                           ((make-forkexec-constructor
                             (list #$(file-append xwayland-satellite
                                                  "/bin/xwayland-satellite")
                                   ":0")
                             #:environment-variables (environ)
                             #:log-file
                             (string-append %user-log-dir
                                            "/xwayland-satellite.log")))))
                      (stop #~(make-kill-destructor)))
                    ;; Do not respawn when Sway exits and closes SWAYSOCK.
                    (shepherd-service
                      (provision '(sworkstyle))
                      (requirement '(sway-session))
                      (auto-start? #f)
                      (respawn? #f)
                      (modules '((shepherd support)))
                      (documentation
                       "Rename Sway workspaces with application icons via sworkstyle.")
                      (start
                       #~(lambda _
                           (and (getenv "SWAYSOCK")
                                ((make-forkexec-constructor
                                  (list #$(file-append sworkstyle "/bin/sworkstyle")
                                        "--deduplicate")
                                  #:environment-variables (environ)
                                  #:log-file
                                  (string-append %user-log-dir
                                                 "/sworkstyle.log"))))))
                      (stop #~(make-kill-destructor)))))))
