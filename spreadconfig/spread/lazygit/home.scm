;;; Lazygit feature — Guix Home layer (package from (spread packages lazygit)
;;; + theme-rendered config.yml via template-file).

(define-module (spread lazygit home)
  #:use-module (gnu home services)
  #:use-module (gnu services)
  #:use-module (spread files)
  #:use-module (spread packages lazygit)
  #:use-module (spread theme)
  #:export (lazygit-home-services))

(define (lazygit-home-services)
  (list
   (simple-service 'spread-lazygit-package
                   home-profile-service-type
                   (list lazygit))
   (simple-service 'spread-lazygit-config
                   home-xdg-configuration-files-service-type
                   `(("lazygit/config.yml"
                      ,(template-file "lazygit-config.yml"
                                      "spread/lazygit/config.yml"
                                      %theme-replacements
                                      #:allow-unused? #t))))))
