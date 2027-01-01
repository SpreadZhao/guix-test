;;; Common Guix System baseline meant to be inherited directly by each host via
;;; `(operating-system (inherit %base-spread-system) ...)'.

(define-module (spread system)
  #:use-module (gnu)
  #:use-module (gnu packages admin)
  #:use-module (gnu packages file)
  #:use-module (gnu packages file-systems)
  #:use-module (gnu packages fonts)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages lsof)
  #:use-module (gnu packages ncurses)
  #:use-module (gnu packages nss)
  #:use-module (gnu packages opencl)
  #:use-module (gnu packages pciutils)
  #:use-module (gnu packages shells)
  #:use-module (gnu packages ssh)
  #:use-module (gnu packages wget)
  #:use-module (gnu services dbus)
  #:use-module (gnu services desktop)
  #:use-module (gnu services linux)
  #:use-module (gnu services networking)
  #:use-module (gnu services shepherd)
  #:use-module (gnu services ssh)
  #:use-module (nonguix)
  #:use-module (spread chromium system)
  #:use-module (spread firewall system)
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

(define %console-vt-colors
  '("vt.default_red=0x00,0xbc,0x6a,0xe6,0x47,0xbc,0x47,0xd4,0x72,0xff,0xb4,0xd7,0x8c,0xe4,0x5f,0xff"
    "vt.default_grn=0x00,0x3f,0x99,0xe6,0xa2,0x3f,0xcc,0xd4,0x73,0x6b,0xcd,0xba,0xd7,0x9a,0xe0,0xff"
    "vt.default_blu=0x00,0x3c,0x55,0xaa,0xed,0x3c,0xb1,0xd4,0x7a,0x6b,0xa8,0x7d,0xff,0xd8,0xc6,0xff"))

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
    (kernel-loadable-modules (list v4l2loopback-linux-module))
    (initrd microcode-initrd)
    (firmware (list linux-firmware))
    (kernel-arguments
     (cons "modprobe.blacklist=usbmouse,usbkbd"
           %console-vt-colors))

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
    ;; ConnMan manages networking; keep system diagnostics and filesystem tools.
    (packages
     (cons* clinfo
            efibootmgr
            exfatprogs
            file
            iproute
            lsof
            ncurses
            net-tools
            nss-certs
            ntfs-3g
            pciutils
            psmisc
            smartmontools
            usbutils
            wget
            (append %base-packages-utils
                    %base-packages-linux)))

    (services
     (append
      (list (service dbus-root-service-type)
            (service polkit-service-type)
            (service elogind-service-type)
            (service udisks-service-type)
            (service upower-service-type)
            (service ntp-service-type)
            (service kernel-module-loader-service-type '("v4l2loopback"))
            (simple-service 'spread-v4l2loopback-modprobe
                            etc-service-type
                            `(("modprobe.d/v4l2loopback.conf"
                               ,(plain-file
                                 "v4l2loopback.conf"
                                 "options v4l2loopback devices=1 video_nr=1 card_label=\"OBS Camera\" exclusive_caps=1\n"))))
            (simple-service 'spread-smartd
                            shepherd-root-service-type
                            (list
                             (shepherd-service
                               (provision '(smartd))
                               (requirement '(user-processes syslogd udev))
                               (documentation "Monitor SMART-capable disks via smartd.")
                               (start
                                #~(make-forkexec-constructor
                                   (list #$(file-append smartmontools "/sbin/smartd")
                                         "-n" "-q" "never"
                                         "-c" #$(plain-file "smartd.conf" "DEVICESCAN\n"))
                                   #:log-file "/var/log/smartd.log"))
                               (stop #~(make-kill-destructor)))))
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
      (firewall-system-services)
      (greetd-system-services)
      (secrets-system-services)
      (steam-system-services)
      (sway-system-services)
      (swaylock-system-services)
      (waydroid-system-services)
      (zerotier-system-services)
      (modify-services
          (remove (lambda (svc)
                    (and (eq? (service-kind svc) mingetty-service-type)
                         (string=? (mingetty-configuration-tty (service-value svc))
                                   "tty1")))
                  %base-services)
        (console-font-service-type
         config =>
         (map (lambda (entry)
                (cons (car entry)
                      (file-append font-terminus
                                   "/share/consolefonts/ter-u28n.psf.gz")))
              config)))))))
