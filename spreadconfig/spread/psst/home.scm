;;; psst Wayland authentication UI (pinentry + Polkit agent) Guix Home layer.

(define-module (spread psst home)
  #:use-module (gnu home services)
  #:use-module (gnu home services shepherd)
  #:use-module (guix gexp)
  #:use-module (spread files)
  #:use-module (spread packages psst-auth)
  #:use-module (spread theme)
  #:export (psst-home-services))

(define* (psst-home-services #:key (zed-device-id #f))
  (list
   (simple-service 'spread-psst-package
                   home-profile-service-type
                   (list psst-auth))
   (simple-service 'spread-psst-config
                   home-xdg-configuration-files-service-type
                   `(("psst/theme.kdl"
                      ,(template-file
                        "psst-theme.kdl"
                        "spread/psst/theme.kdl.in"
                        %theme-all-replacements
                        #:allow-unused? #t))))
   (simple-service 'spread-psst-shepherd
                   home-shepherd-service-type
                   (list
                    (shepherd-service
                      (provision '(psst-polkit-agent))
                      (requirement '(dbus sway-session))
                      (auto-start? #f)
                      (respawn? #f)
                      (modules '((shepherd support) (srfi srfi-1)))
                      (documentation "Run psst Polkit authentication agent for Sway.")
                      (start
                       #~(lambda _
                           (let ((env
                                  #$(if zed-device-id
                                        #~(cons #$(string-append "ZED_DEVICE_ID="
                                                                 zed-device-id)
                                                (remove (lambda (entry)
                                                          (string-prefix? "ZED_DEVICE_ID="
                                                                          entry))
                                                        (environ)))
                                        #~(environ))))
                             ((make-forkexec-constructor
                               (list #$(file-append psst-auth
                                                    "/bin/psst-polkit-agent"))
                               #:environment-variables env
                               #:log-file
                               (string-append %user-log-dir
                                              "/psst-polkit-agent.log"))))))
                      (stop #~(make-kill-destructor)))))))
