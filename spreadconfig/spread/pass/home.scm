;;; Password Store (`pass') Guix Home layer: CLI, `pmenu', Secret Service
;;; (`pass-secret-service'), and Secret portal (`pass-secret-portal').

(define-module (spread pass home)
  #:use-module (gnu home services)
  #:use-module (gnu home services shepherd)
  #:use-module (gnu packages password-utils)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:use-module (spread files)
  #:use-module (spread packages pass-secret-portal)
  #:use-module (spread packages pass-secret-service)
  #:export (pass-home-services))

(define (pass-home-services)
  (list
   (simple-service 'spread-pass-packages
                   home-profile-service-type
                   (list password-store
                         pass-secret-portal))
   (simple-service 'spread-pass-env-vars
                   home-environment-variables-service-type
                   '(("PASSWORD_STORE_DIR" . "$HOME/.password-store")))
   (simple-service 'spread-pass-files
                   home-files-service-type
                   `((".local/bin/pmenu"
                      ,(repo-link "spread/pass/pmenu"))
                     (".local/share/applications/pmenu.desktop"
                      ,(plain-file
                        "pmenu.desktop"
                        (string-append
                         "[Desktop Entry]\n"
                         "Name=pmenu\n"
                         "Exec=" %repo-runtime-dir "/spread/pass/pmenu\n"
                         "Type=Application\n")))))
   (simple-service 'spread-pass-secret-shepherd
                   home-shepherd-service-type
                   (list
                    ;; Started when ~/.password-store/.gpg-id exists so a fresh
                    ;; host can activate before cloning the password store.
                    (shepherd-service
                      (provision '(pass-secret-service))
                      (requirement '(dbus sway-session))
                      (auto-start? #f)
                      (respawn? #f)
                      (modules '((shepherd support) (srfi srfi-1)))
                      (documentation
                       "Expose ~/.password-store via org.freedesktop.secrets.")
                      (start
                       #~(lambda _
                           (let* ((home (or (let ((v (getenv "HOME")))
                                              (and v (not (string-null? v)) v))
                                            (passwd:dir (getpwuid (getuid)))))
                                  (store (or (let ((v (getenv "PASSWORD_STORE_DIR")))
                                               (and v (not (string-null? v)) v))
                                             (string-append home "/.password-store")))
                                  (gnupg-home (or (let ((v (getenv "GNUPGHOME")))
                                                    (and v (not (string-null? v)) v))
                                                  (string-append home "/.gnupg"))))
                             (and (file-exists? (string-append store "/.gpg-id"))
                                  ((make-forkexec-constructor
                                    (list #$(file-append pass-secret-service
                                                         "/bin/pass_secret_service")
                                          "--path" store)
                                    #:environment-variables
                                    (cons (string-append "GNUPGHOME=" gnupg-home)
                                          (remove (lambda (entry)
                                                    (string-prefix? "GNUPGHOME="
                                                                    entry))
                                                  (environ)))
                                    #:log-file
                                    (string-append %user-log-dir
                                                   "/pass-secret-service.log")))))))
                      (stop #~(make-kill-destructor)))))))
