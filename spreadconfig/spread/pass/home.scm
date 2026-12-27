;;; Password Store (`pass') Guix Home layer (CLI, `pmenu', and desktop entry).

(define-module (spread pass home)
  #:use-module (gnu home services)
  #:use-module (gnu packages password-utils)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:use-module (spread files)
  #:export (pass-home-services))

(define (pass-home-services)
  (list
   (simple-service 'spread-pass-package
                   home-profile-service-type
                   (list password-store))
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
                         "Type=Application\n")))))))
