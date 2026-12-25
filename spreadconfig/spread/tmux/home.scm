;;; Tmux feature — Guix Home layer (theme template -> store).

(define-module (spread tmux home)
  #:use-module (gnu home services)
  #:use-module (gnu packages tmux)
  #:use-module (gnu services)
  #:use-module (spread files)
  #:use-module (spread theme)
  #:export (tmux-home-services))

(define (tmux-home-services)
  (list
   (simple-service 'spread-tmux-package
                   home-profile-service-type
                   (list tmux))
   (simple-service 'spread-tmux-config
                   home-xdg-configuration-files-service-type
                   `(("tmux/tmux.conf"
                      ,(template-file "tmux.conf"
                                      "spread/tmux/tmux.conf"
                                      %theme-replacements
                                      #:allow-unused? #t))))))
