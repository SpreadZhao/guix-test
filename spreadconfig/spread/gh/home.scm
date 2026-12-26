;;; GitHub CLI Guix Home layer.
;;; Config is repo-linked; credentials point out-of-store to the sops-guix
;;; runtime ramfs secret so cleartext tokens never enter /gnu/store.

(define-module (spread gh home)
  #:use-module (gnu home services)
  #:use-module (gnu packages version-control)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:use-module (spread files)
  #:use-module (spread secrets system)
  #:export (gh-home-services))

(define (gh-home-services)
  (list
   (simple-service 'spread-gh-package
                   home-profile-service-type
                   (list github-cli))
   (simple-service 'spread-gh-config
                   home-xdg-configuration-files-service-type
                   `(("gh/config.yml" ,(repo-link "spread/gh/config.yml"))
                     ("gh/hosts.yml"
                      ,(computed-file
                        "gh-hosts-secret-link"
                        #~(symlink #$%gh-hosts-secret-path #$output)))))))
