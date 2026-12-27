;;; fnott Wayland notification daemon Guix Home layer.

(define-module (spread fnott home)
  #:use-module (gnu home services)
  #:use-module (gnu home services shepherd)
  #:use-module (gnu packages window-management)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:use-module (spread files)
  #:use-module (spread theme)
  #:export (fnott-home-services))

(define (fnott-home-services)
  (list
   (simple-service 'spread-fnott-package
                   home-profile-service-type
                   (list fnott))
   (simple-service 'spread-fnott-config
                   home-xdg-configuration-files-service-type
                   `(("fnott/fnott.ini"
                      ,(template-file
                        "fnott.ini"
                        "spread/fnott/fnott.ini.in"
                        %theme-all-replacements
                        #:allow-unused? #t))))
   (simple-service 'spread-fnott-desktop
                   home-files-service-type
                   `((".local/share/applications/clear_notifications.desktop"
                      ,(mixed-text-file
                        "clear_notifications.desktop"
                        "[Desktop Entry]\n"
                        "Name=Clear Notifications\n"
                        "Comment=Dismiss all active notifications\n"
                        "Exec=" fnott "/bin/fnottctl dismiss all\n"
                        "Type=Application\n"))))
   (simple-service 'spread-fnott-shepherd
                   home-shepherd-service-type
                   (list
                    (shepherd-service
                      (provision '(fnott))
                      (requirement '(dbus sway-session))
                      (auto-start? #f)
                      (respawn? #f)
                      (modules '((shepherd support)))
                      (documentation "Run fnott notification daemon for Sway.")
                      (start
                       #~(lambda _
                           ((make-forkexec-constructor
                             (list #$(file-append fnott "/bin/fnott"))
                             #:environment-variables (environ)
                             #:log-file
                             (string-append %user-log-dir "/fnott.log")))))
                      (stop #~(make-kill-destructor)))))))
