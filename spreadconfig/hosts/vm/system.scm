;; Host configuration for the QEMU/KVM migration VM.
;; Inherits %base-spread-system directly using standard Guix syntax;
;; only VM-specific overrides are listed here.

(use-modules (gnu)
             (gnu services guix)
             (gnu services shepherd)
             (gnu services ssh)
             (guix gexp)
             (guix modules)
             (spread home)
             (spread system))

(define %vm-proxy "http://10.0.2.2:7897")

(operating-system
  (inherit %base-spread-system)
  (host-name "guix-vm")

  ;; Keep firmware minimal for QEMU virtio; real hosts inherit linux-firmware.
  (firmware %base-firmware)

  ;; VM-only: lock crisp 16:10 (2x integer scale of 2880x1800) console mode and
  ;; prevent VT blanking from turning off virtio-gpu scanout.
  (kernel-arguments
   (cons* "consoleblank=0"
          "video=Virtual-1:1440x900@60"
          (operating-system-user-kernel-arguments %base-spread-system)))

  ;; VM-only: share host repo directly at ~/workspaces/spreadconfig.
  ;; Order after user-homes (via vm-workspaces-dir) so creating the mount point
  ;; on a fresh disk does not pre-create /home/spreadzhao or ~/workspaces as root.
  (file-systems
   (cons* (file-system
            (mount-point "/home/spreadzhao/workspaces/spreadconfig")
            (device "host-repo")
            (type "9p")
            (options "trans=virtio,version=9p2000.L,cache=none,msize=1048576")
            (shepherd-requirements '(vm-workspaces-dir))
            (mount-may-fail? #t)
            (create-mount-point? #t)
            (needed-for-boot? #f)
            (check? #f))
          (operating-system-file-systems %base-spread-system)))

  ;; VM-only password ("1"); real hosts omit this and use passwd / sops.
  (users
   (cons* (user-account
            (inherit %base-spread-user)
            (password (crypt "1" "$6$guixvmtest")))
          %base-user-accounts))

  ;; VM-only: passwordless sudo for local test convenience.
  (sudoers-file
   (plain-file "sudoers"
               "root ALL=(ALL) ALL\n%wheel ALL=(ALL) NOPASSWD: ALL\n"))

  (services
   (cons* (simple-service
           'vm-workspaces-dir
           shepherd-root-service-type
           (list (shepherd-service
                   (provision '(vm-workspaces-dir))
                   (requirement '(user-homes))
                   (documentation
                    "Ensure ~/workspaces is owned by spreadzhao before mounting host-repo.")
                   (one-shot? #t)
                   (modules '((gnu build activation)))
                   (start (with-imported-modules (source-module-closure
                                                  '((gnu build activation)))
                            #~(lambda _
                                (mkdir-p/perms "/home/spreadzhao/workspaces"
                                               (getpwnam "spreadzhao")
                                               #o755)
                                #t))))))
          (simple-service
           'vm-host-repo-before-user-processes
           user-processes-service-type
           '(file-system-/home/spreadzhao/workspaces/spreadconfig))
          (service guix-home-service-type
                   `(("spreadzhao" ,(make-home #:host-slug "vm"
                                               #:proxy %vm-proxy
                                               #:clash-verge-autostart? #f))))
          (modify-services (operating-system-user-services %base-spread-system)
            (openssh-service-type config =>
                                  (openssh-configuration
                                    (inherit config)
                                    (authorized-keys
                                     `(("spreadzhao" ,(local-file "id_ed25519.pub"))
                                       ("root" ,(local-file "id_ed25519.pub"))))))
            (guix-service-type config =>
                               (guix-configuration
                                 (inherit config)
                                 (http-proxy %vm-proxy)))))))
