;;; foot Wayland terminal emulator and server Shepherd service.

(define-module (spread foot home)
  #:use-module (gnu home services)
  #:use-module (gnu home services shepherd)
  #:use-module (gnu packages gnome)
  #:use-module (gnu packages terminals)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:use-module (spread files)
  #:use-module (spread theme)
  #:export (foot-home-services))

(define (foot-home-services)
  (list
   (simple-service 'spread-foot-packages
                   home-profile-service-type
                   (list foot libnotify))
   (simple-service 'spread-foot-env
                   home-environment-variables-service-type
                   '(("TERMINAL" . "foot")))
   (simple-service 'spread-foot-config
                   home-xdg-configuration-files-service-type
                   `(("foot/foot.ini"
                      ,(template-file
                        "foot.ini"
                        "spread/foot/foot.ini.in"
                        %theme-all-replacements
                        #:allow-unused? #t))))
   (simple-service 'spread-foot-scripts
                   home-files-service-type
                   `((".local/bin/foot-notify"
                      ,(repo-link "spread/foot/foot-notify"))
                     (".local/bin/start_floating_foot.sh"
                      ,(repo-link "spread/foot/start_floating_foot.sh"))))
   (simple-service 'spread-foot-shepherd
                   home-shepherd-service-type
                   (list
                    ;; Disable respawn so foot --server's EPIPE exit on
                    ;; compositor shutdown does not race logout.
                    (shepherd-service
                      (provision '(foot-server))
                      (requirement '(sway-session))
                      (auto-start? #f)
                      (respawn? #f)
                      (modules '((shepherd support)))
                      (documentation "Run foot terminal server for the active Sway session.")
                      (start
                       #~(lambda _
                           ((make-forkexec-constructor
                             (list #$(file-append foot "/bin/foot") "--server")
                             #:environment-variables (environ)
                             #:log-file
                             (string-append %user-log-dir "/foot-server.log")))))
                      (stop #~(make-kill-destructor)))))))
