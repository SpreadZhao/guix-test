;;; greetd + tuigreet login manager Guix System layer.
;;; Runs on VT1 (caller removes tty1 mingetty from %base-services).

(define-module (spread greetd system)
  #:use-module (gnu packages admin)
  #:use-module (gnu services)
  #:use-module (gnu services base)
  #:use-module (gnu system pam)
  #:use-module (guix gexp)
  #:use-module (srfi srfi-1)
  #:export (make-tuigreet-command
            greetd-system-services))

(define* (make-tuigreet-command #:key (battery? #f))
  (let ((tuigreet-config
         (plain-file
          "tuigreet.toml"
          (string-append
           "[display]\n"
           "show_time = true\n"
           "battery = " (if battery? "true" "false") "\n"
           "\n"
           "[remember]\n"
           "username = true\n"
           "user_session = true\n"
           "\n"
           "[secret]\n"
           "mode = \"characters\"\n"
           "\n"
           "[session]\n"
           "sessions_dirs = [\"/run/current-system/profile/share/wayland-sessions\"]\n"))))
    (program-file
     "tuigreet-greeter"
     #~(execl #$(file-append tuigreet "/bin/tuigreet")
              "tuigreet"
              "--config" #$tuigreet-config))))

(define (pam-mount-entry? entry)
  (let ((mod (pam-entry-module entry)))
    (and (file-append? mod)
         (equal? (file-append-suffix mod)
                 '("/lib/security/pam_mount.so")))))

(define* (greetd-system-services #:key (battery? #f))
  (let ((tuigreet-command (make-tuigreet-command #:battery? battery?)))
    (list
     (simple-service 'tuigreet-cache-dir
                     activation-service-type
                     #~(begin
                         (use-modules (guix build utils))
                         (let ((pw (getpwnam "greeter"))
                               (dir "/var/cache/tuigreet"))
                           (mkdir-p dir)
                           (chown dir (passwd:uid pw) (passwd:gid pw))
                           (chmod dir #o755))))
     (service greetd-service-type
              (greetd-configuration
                (greeter-supplementary-groups '("video" "input"))
                (terminals
                 (list (greetd-terminal-configuration
                         (terminal-vt "1")
                         (terminal-switch #t)
                         (default-session-command tuigreet-command))))))
     ;; Upstream greetd-service-type unconditionally injects pam_mount.so to
     ;; mount /run/user/<uid>. With elogind enabled, that double-mounts
     ;; /run/user/<uid> over elogind's tmpfs and hides existing user sockets.
     ;; Placed after greetd-service-type so our PAM transformer runs last.
     (simple-service 'greetd-strip-pam-mount
                     pam-root-service-type
                     (list
                      (pam-extension
                       (transformer
                        (lambda (pam)
                          (pam-service
                           (inherit pam)
                           (auth (remove pam-mount-entry?
                                         (pam-service-auth pam)))
                           (session (remove pam-mount-entry?
                                            (pam-service-session pam))))))))))))
