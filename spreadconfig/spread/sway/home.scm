;;; Sway compositor, i3status-rust, sworkstyle, xwayland-satellite, swayidle,
;;; screenshot helpers, shmooz, and session Shepherd services.

(define-module (spread sway home)
  #:use-module (gnu home services)
  #:use-module (gnu home services shepherd)
  #:use-module (gnu packages admin)
  #:use-module (gnu packages base)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages gnome)
  #:use-module (gnu packages image)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages ocr)
  #:use-module (gnu packages python)
  #:use-module (gnu packages python-xyz)
  #:use-module (gnu packages rust-apps)
  #:use-module (gnu packages web)
  #:use-module (gnu packages window-management)
  #:use-module (gnu packages xorg)
  #:use-module (guix gexp)
  #:use-module (guix profiles)
  #:use-module (spread files)
  #:use-module (spread packages shmooz)
  #:use-module (spread packages sni-watcher)
  #:use-module (spread packages sworkstyle)
  #:use-module (spread packages wayfreeze)
  #:export (sway-home-services))

(define %sway-tray-helper
  (let ((tray-profile
         (profile
          (name "sway-tray-python")
          (content (packages->manifest (list python python-dbus))))))
    (computed-file
     "sway-tray"
     #~(begin
         (call-with-output-file #$output
           (lambda (port)
             (format port "#!~a~%" #$(file-append bash-minimal "/bin/sh"))
             (display "set -eu\n" port)
             (format port "GUIX_PROFILE=~a~%" #$tray-profile)
             (display "set +u\n. \"$GUIX_PROFILE/etc/profile\"\nset -u\n" port)
             (format port "exec ~a/bin/python3 -B ~a/spread/sway/scripts/tray.py \"$@\"~%"
                     #$tray-profile
                     #$%repo-runtime-dir)))
         (chmod #$output #o555)))))

(define (swayidle-command-gexp)
  (let ((swaymsg (file-append sway "/bin/swaymsg")))
    #~(let* ((turn-off (string-append #$swaymsg " \"output * power off\""))
             (restore (string-append #$swaymsg " \"output * power on\""))
             (is-locked
              (string-append #$(file-append procps "/bin/pgrep")
                             " -u \"$(" #$(file-append coreutils "/bin/id")
                             " -u)\" -f '^([^ ]*/)?swaylock( |$)' > /dev/null"))
             (lock-cmd
              (string-append is-locked " || "
                             #$(file-append swaylock "/bin/swaylock")))
             (when-enabled
              (lambda (cmd)
                (string-append
                 "if [ ! -e \"${XDG_CONFIG_HOME:-$HOME/.config}/swayidle/desktop-idle-disabled\" ]; then "
                 cmd "; fi"))))
        (list #$(file-append swayidle "/bin/swayidle")
              "-C" "/dev/null"
              "-w"
              "timeout" "30"
              (string-append "if " is-locked "; then " turn-off "; fi")
              "resume"
              (string-append "if " is-locked "; then " restore "; fi")
              "timeout" "600"
              (when-enabled turn-off)
              "resume"
              (when-enabled restore)
              "timeout" "605"
              (when-enabled lock-cmd)
              "lock"
              (string-append "{ " lock-cmd "; } && "
                             #$(file-append coreutils "/bin/sleep")
                             " 0.5 && if " is-locked "; then "
                             #$(file-append shepherd-1.0 "/bin/herd")
                             " trigger-idle swayidle; fi")
              "before-sleep" lock-cmd
              "after-resume" restore))))

(define* (sway-home-services #:key (host-conf #f))
  (list
   (simple-service 'spread-sway-packages
                   home-profile-service-type
                   (list sway
                         swayidle
                         i3status-rust
                         sworkstyle
                         sni-watcher
                         xwayland-satellite
                         jq
                         adwaita-icon-theme
                         brightnessctl
                         grim
                         slurp
                         wayfreeze
                         shmooz
                         tesseract-ocr
                         tesseract-ocr-tessdata-fast))
   (simple-service 'spread-sway-cursor-env
                   home-environment-variables-service-type
                   '(("XCURSOR_THEME" . "Adwaita")
                     ("XCURSOR_SIZE" . "36")))
   (simple-service 'spread-sway-config
                   home-xdg-configuration-files-service-type
                   `(("sway/config" ,(repo-link "spread/sway/config"))
                     ("sway/host.conf"
                      ,(or host-conf (repo-link "spread/sway/host.conf")))
                     ("i3status-rust/config.toml"
                      ,(repo-link "spread/sway/i3status-rust.toml"))
                     ("sworkstyle/config.toml"
                      ,(repo-link "spread/sway/sworkstyle.toml"))))
   (simple-service 'spread-sway-files
                   home-files-service-type
                   `((".local/bin/sway-session"
                      ,(repo-link "spread/sway/scripts/sway-session.sh"))
                     (".local/libexec/sway-tray"
                      ,%sway-tray-helper)
                     (".local/share/applications/toggle_monitor.desktop"
                      ,(plain-file
                        "toggle_monitor.desktop"
                        (string-append
                         "[Desktop Entry]\n"
                         "Name=Toggle Monitor\n"
                         "Comment=Enable or disable a connected display\n"
                         "Exec=" %repo-runtime-dir "/spread/sway/scripts/toggle_output.sh\n"
                         "Type=Application\n")))
                     (".local/share/applications/lock_policy.desktop"
                      ,(plain-file
                        "lock_policy.desktop"
                        (string-append
                         "[Desktop Entry]\n"
                         "Name=Screen Timeout\n"
                         "Comment=Choose when the unlocked desktop turns the displays off\n"
                         "Exec=" %repo-runtime-dir "/spread/sway/scripts/lock_policy.sh\n"
                         "Type=Application\n")))))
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
                      (stop #~(make-kill-destructor)))
                    ;; StatusNotifierWatcher D-Bus daemon for tray apps.
                    (shepherd-service
                      (provision '(sni-watcher))
                      (requirement '(dbus sway-session))
                      (auto-start? #f)
                      (respawn? #f)
                      (modules '((shepherd support)))
                      (documentation
                       "Provide org.kde.StatusNotifierWatcher on the session bus.")
                      (start
                       #~(lambda _
                           ((make-forkexec-constructor
                             (list #$(file-append sni-watcher
                                                  "/bin/sni-watcher"))
                             #:environment-variables (environ)
                             #:log-file
                             (string-append %user-log-dir
                                            "/sni-watcher.log")))))
                      (stop #~(make-kill-destructor)))
                    ;; Idle timeout and elogind sleep/lock handler for Sway.
                    (shepherd-service
                      (provision '(swayidle))
                      (requirement '(dbus sway-session))
                      (auto-start? #f)
                      (respawn? #f)
                      (modules '((shepherd service) (shepherd support)))
                      (documentation
                       "Manage display blanking and screen locking via swayidle.")
                      (start
                       #~(lambda _
                           ((make-forkexec-constructor
                             #$(swayidle-command-gexp)
                             #:environment-variables (environ)
                             #:log-file
                             (string-append %user-log-dir "/swayidle.log")))))
                      (stop
                       #~(lambda (running)
                           (let ((stopped ((make-kill-destructor) running))
                                 (sock (getenv "SWAYSOCK")))
                             (when (and sock (file-exists? sock))
                               (false-if-exception
                                (system* #$(file-append sway "/bin/swaymsg")
                                         "-q" "-s" sock "output * power on")))
                             stopped)))
                      (actions
                       (list
                        (shepherd-action
                          (name 'trigger-idle)
                          (documentation
                           "Send SIGUSR1 to swayidle to trigger immediate idle.")
                          (procedure
                           #~(lambda (running)
                               (and running
                                    (false-if-exception
                                     (begin
                                       (kill (if (integer? running)
                                                 running
                                                 (process-id running))
                                             SIGUSR1)
                                       #t)))))))))))))
