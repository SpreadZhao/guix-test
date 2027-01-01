;;; GnuPG and gpg-agent Guix Home layer (Wayland pinentry via psst-pinentry).

(define-module (spread gnupg home)
  #:use-module (gnu home services)
  #:use-module (gnu home services gnupg)
  #:use-module (gnu home services shells)
  #:use-module (gnu packages gnupg)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:use-module (spread packages psst-auth)
  #:export (gnupg-home-services))

(define* (gnupg-home-services #:key (zed-device-id #f))
  (let ((pinentry
         (if zed-device-id
             (program-file
              "psst-pinentry-scoped"
              #~(begin
                  (setenv "ZED_DEVICE_ID" #$zed-device-id)
                  (apply execl
                         #$(file-append psst-auth "/bin/psst-pinentry")
                         "psst-pinentry"
                         (cdr (command-line)))))
             (file-append psst-auth "/bin/psst-pinentry"))))
    (list
     (simple-service 'spread-gnupg-packages
                     home-profile-service-type
                     (list gnupg))
     (service home-gpg-agent-service-type
              (home-gpg-agent-configuration
                (gnupg gnupg)
                (pinentry-program pinentry)
                (default-cache-ttl 86400)
                (max-cache-ttl 86400)
                (ssh-support? #f)))
     (simple-service 'spread-gnupg-zsh-tty
                     home-zsh-service-type
                     (home-zsh-extension
                      (zshrc
                       (list (plain-file
                              "gnupg-tty.zsh"
                              "if [[ -t 0 ]]; then\n  GPG_TTY=$(tty)\n  export GPG_TTY\nfi\n"))))))))
