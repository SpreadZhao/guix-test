;;; darkman color-scheme portal daemon (always dark mode).

(define-module (spread darkman home)
  #:use-module (gnu home services)
  #:use-module (gnu home services shepherd)
  #:use-module (gnu packages xdisorg)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:export (darkman-home-services))

(define (darkman-home-services)
  (list
   (simple-service 'spread-darkman-package
                   home-profile-service-type
                   (list darkman))
   (simple-service 'spread-darkman-config
                   home-xdg-configuration-files-service-type
                   `(("darkman/config.yaml"
                      ,(plain-file
                        "darkman-config.yaml"
                        "usegeoclue: false\nportal: true\n"))))
   (simple-service 'spread-darkman-shepherd
                   home-shepherd-service-type
                   (list
                    (shepherd-service
                      (provision '(darkman))
                      (requirement '(dbus sway-session))
                      (auto-start? #f)
                      (respawn? #f)
                      (modules '((shepherd support)))
                      (documentation
                       "Provide org.freedesktop.impl.portal.Settings dark preference.")
                      (start
                       #~(lambda _
                           ((make-forkexec-constructor
                             (list #$(file-append darkman "/bin/darkman")
                                   "run")
                             #:environment-variables (environ)
                             #:log-file
                             (string-append %user-log-dir "/darkman.log")))))
                      (stop #~(make-kill-destructor)))))))
