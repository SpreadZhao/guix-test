;;; GnuPG and gpg-agent Guix Home layer.
;;; Uses pinentry-tty for headless/TTY sessions until a Wayland pinentry is
;;; wired in Stage 3.

(define-module (spread gnupg home)
  #:use-module (gnu home services)
  #:use-module (gnu home services gnupg)
  #:use-module (gnu home services shells)
  #:use-module (gnu packages gnupg)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:export (gnupg-home-services))

(define (gnupg-home-services)
  (list
   (simple-service 'spread-gnupg-packages
                   home-profile-service-type
                   (list gnupg pinentry-tty))
   (service home-gpg-agent-service-type
            (home-gpg-agent-configuration
              (gnupg gnupg)
              (pinentry-program (file-append pinentry-tty "/bin/pinentry-tty"))
              (default-cache-ttl 86400)
              (max-cache-ttl 86400)
              (ssh-support? #f)))
   (simple-service 'spread-gnupg-zsh-tty
                   home-zsh-service-type
                   (home-zsh-extension
                    (zshrc
                     (list (plain-file
                            "gnupg-tty.zsh"
                            "if [[ -t 0 ]]; then\n  GPG_TTY=$(tty)\n  export GPG_TTY\nfi\n")))))))
