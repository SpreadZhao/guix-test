;;; Common Guix System baseline meant to be inherited directly by each host via
;;; `(operating-system (inherit %base-spread-system) ...)'.

(define-module (spread system)
  #:use-module (gnu)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages ncurses)
  #:use-module (gnu packages nss)
  #:use-module (gnu packages shells)
  #:use-module (gnu packages ssh)
  #:use-module (gnu services dbus)
  #:use-module (gnu services desktop)
  #:use-module (gnu services networking)
  #:use-module (gnu services ssh)
  #:use-module (nonguix)
  #:use-module (spread chromium system)
  #:use-module (spread greetd system)
  #:use-module (spread secrets system)
  #:use-module (spread steam system)
  #:use-module (spread sway system)
  #:use-module (spread swaylock system)
  #:use-module (spread waydroid system)
  #:use-module (spread zerotier system)
  #:use-module (srfi srfi-1)
  #:export (%base-spread-user
            %base-spread-system))

(define %base-spread-user
  (user-account
    (name "spreadzhao")
    (comment "SpreadZhao")
    (group "users")
    (home-directory "/home/spreadzhao")
    (shell (file-append zsh "/bin/zsh"))
    (supplementary-groups '("wheel" "netdev" "audio" "video"))))

(define %base-spread-system
  (operating-system
    (host-name "guix")
    (timezone "Asia/Shanghai")
    (locale "en_US.utf8")

    (kernel linux-lts)
    (initrd microcode-initrd)
    (firmware (list linux-firmware))
    (kernel-arguments '("modprobe.blacklist=usbmouse,usbkbd"))

    (bootloader
     (bootloader-configuration
       (bootloader grub-efi-bootloader)
       (targets (list "/boot/efi"))))

    (file-systems
     (cons* (file-system
              (mount-point "/")
              (device (file-system-label "guix-root"))
              (type "ext4"))
            (file-system
              (mount-point "/boot/efi")
              (device (file-system-label "GUIX-EFI"))
              (type "vfat"))
            %base-file-systems))

    (users (cons* %base-spread-user %base-user-accounts))

    ;; Minimal base packages: omit %base-packages-interactive (editors/docs)
    ;; and omit %base-packages-networking (dhcpcd/iw/wireless-tools) now that
    ;; ConnMan manages networking; keep only iproute, ncurses and nss-certs.
    (packages
     (cons* iproute
            ncurses
            nss-certs
            (append %base-packages-utils
                    %base-packages-linux)))

    (services
     (append
      (list (service dbus-root-service-type)
            (service polkit-service-type)
            (service elogind-service-type)
            (service pam-limits-service-type
                     (list (pam-limits-entry "@audio" 'both 'rtprio 95)
                           (pam-limits-entry "@audio" 'both 'memlock 'unlimited)))
            (service connman-service-type)
            (service openssh-service-type
                     (openssh-configuration
                       (openssh openssh-sans-x)
                       (permit-root-login 'prohibit-password)
                       (password-authentication? #t)))
            (simple-service 'nonguix-setup guix-service-type
                            (guix-extension
                              (channels %nonguix-channels)
                              (authorized-keys %nonguix-keys)
                              (substitute-urls
                               (cons "https://cache-cdn.guix.moe"
                                     %nonguix-substitute-urls)))))
      (chromium-system-services)
      (greetd-system-services)
      (secrets-system-services)
      (steam-system-services)
      (sway-system-services)
      (swaylock-system-services)
      (waydroid-system-services)
      (zerotier-system-services)
      (remove (lambda (svc)
                (and (eq? (service-kind svc) mingetty-service-type)
                     (string=? (mingetty-configuration-tty (service-value svc))
                               "tty1")))
              %base-services)))))
