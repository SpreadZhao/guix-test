;;; Host configuration for ASUS ROG Zephyrus M16 (Intel CPU + Intel iGPU /
;;; NVIDIA RTX 3060 Mobile hybrid laptop).
;;; Applies Nonguix replace-mesa to both the operating-system and Guix Home
;;; (guix-home-service-type lowers Home in a separate store monad, so OS-level
;;; transformation alone does not reach Home packages).
;;;
;;; ASUS daemons:
;;; - supergfxd is omitted (upstream invokes systemctl and mutates
;;;   /etc/modprobe.d at runtime; NVIDIA dynamic PM + prime-run handle hybrid
;;;   offload and D3cold sleep directly).
;;; - asusd is deferred until bare-metal testing; TLP handles charge threshold
;;;   (0/80) and AC/BAT platform profile + EPP switching in its place.

(use-modules (gnu)
             (gnu home services)
             (gnu packages linux)
             (gnu packages video)
             (gnu services desktop)
             (gnu services guix)
             (gnu services linux)
             (gnu services networking)
             (gnu services pm)
             (gnu services shepherd)
             (guix gexp)
             (guix modules)
             (hosts zephyrus-m16 gaomon)
             (nongnu packages nvidia)
             (nongnu packages video)
             (nongnu services nvidia)
             (spread bluetooth system)
             (spread files)
             (spread greetd system)
             (spread home)
             (spread input-remapper system)
             (spread packages nvtop)
             (spread packages ryubing)
             (spread system)
             (srfi srfi-1))

(define %local-proxy "http://127.0.0.1:7897")

(define %zephyrus-ntp-servers
  (map (lambda (addr)
         (ntp-server
           (type 'server)
           (address addr)
           (options '("iburst"))))
       '("ntp.aliyun.com"
         "time1.cloud.tencent.com"
         "ntp.ntsc.ac.cn")))

(define %zephyrus-wireplumber-audio-conf
  "monitor.alsa.rules = [
  {
    matches = [
      {
        device.name = \"alsa_card.pci-0000_00_1f.3\"
      }
    ]
    actions = {
      update-props = {
        device.profile = \"output:analog-stereo+input:analog-stereo\"
        session.dont-restore-off-profile = true
      }
    }
  }
]
")

(define %zephyrus-home-extra-services
  (append
   (list
    (simple-service 'zephyrus-home-packages
                    home-profile-service-type
                    (list nvtop ryubing))
    (simple-service 'zephyrus-wireplumber-audio
                    home-xdg-configuration-files-service-type
                    `(("wireplumber/wireplumber.conf.d/51-zephyrus-m16-audio.conf"
                       ,(plain-file "51-zephyrus-m16-audio.conf"
                                    %zephyrus-wireplumber-audio-conf)))))
   (gaomon-tablet-home-services)))

(replace-mesa
 (operating-system
   (inherit %base-spread-system)
   (host-name "zephyrus-m16")

   (initrd-modules
    (append '("nvme"
              "xhci_pci"
              "thunderbolt"
              "usbhid"
              "usb_storage"
              "sd_mod"
              "sdhci_pci")
            (operating-system-initrd-modules %base-spread-system)))

   (kernel-arguments
    (append
     '("video=efifb:auto"
       "modprobe.blacklist=usbmouse,usbkbd,nouveau,nova_core,nvidiafb"
       "nvidia-drm.modeset=1"
       "nvidia-drm.fbdev=1"
       "nvidia.NVreg_DynamicPowerManagement=0x02"
       "nvidia.NVreg_PreserveVideoMemoryAllocations=1"
       "nvidia.NVreg_UseKernelSuspendNotifiers=1")
     (remove (lambda (arg)
               (string-prefix? "modprobe.blacklist=" arg))
             (operating-system-user-kernel-arguments %base-spread-system))))

   ;; Reuse current bare-metal partition UUIDs (ESP mounted at /boot/efi for
   ;; Guix GRUB EFI; verify with `lsblk -f` before bare-metal installation).
   (file-systems
    (cons* (file-system
             (mount-point "/")
             (device (uuid "d7af7009-dfb2-4c95-baf2-4df6d1a73807" 'ext4))
             (type "ext4"))
           (file-system
             (mount-point "/boot/efi")
             (device (uuid "C446-F9DE" 'fat32))
             (type "vfat")
             (options "fmask=0077,dmask=0077"))
           (file-system
             (mount-point "/data")
             (device (uuid "525ef6ef-0aa2-4732-969b-ca9aef4dcf56" 'ext4))
             (type "ext4")
             (mount-may-fail? #t)
             (create-mount-point? #t)
             (needed-for-boot? #f))
           %base-file-systems))

   ;; Intel Alder Lake VA-API media driver, diagnostic tool, and tlp-stat.
   (packages
    (cons* intel-media-driver/nonfree
           libva-utils
           tlp
           (operating-system-packages %base-spread-system)))

   (services
    (append
     (list (simple-service 'zephyrus-kernel-modules
                           kernel-module-loader-service-type
                           '("kvm-intel"))
           (simple-service 'zephyrus-nvidia-modprobe
                           etc-service-type
                           `(("modprobe.d/nvidia.conf"
                              ,(plain-file "nvidia.conf"
                                           "softdep nvidia post: nvidia-uvm\n"))))
           (service nvidia-service-type
                    (nvidia-configuration
                      (driver nvda)
                      (module nvidia-module-open)
                      (powerd #t)))
           ;; Run after file-system-/data so /data/spreadzhao is created on the
           ;; mounted /data filesystem rather than under an empty mount point on /.
           (simple-service
            'zephyrus-data-dir
            shepherd-root-service-type
            (list
             (shepherd-service
               (provision '(zephyrus-data-dir))
               (requirement '(file-system-/data))
               (documentation "Ensure /data/spreadzhao exists when /data is mounted.")
               (one-shot? #t)
               (modules '((gnu build activation)))
               (start (with-imported-modules (source-module-closure
                                              '((gnu build activation)))
                        #~(lambda _
                            (when (and (file-exists? "/data")
                                       (not (= (stat:dev (stat "/data"))
                                               (stat:dev (stat "/")))))
                              (mkdir-p/perms "/data/spreadzhao"
                                             (getpwnam "spreadzhao")
                                             #o755))
                            #t))))))
           ;; Manage 0/80 charge threshold, USB denylist, and AC/BAT power
           ;; profiles via TLP while asusd is deferred.
           (service tlp-service-type
                    (tlp-configuration
                      (start-charge-thresh-bat0 0)
                      (stop-charge-thresh-bat0 80)
                      (usb-blacklist "04e8:6860")
                      (platform-profile-on-ac "performance")
                      (platform-profile-on-bat "low-power")
                      (cpu-energy-perf-policy-on-ac "performance")
                      (cpu-energy-perf-policy-on-bat "power")))
           (service guix-home-service-type
                    `(("spreadzhao"
                       ,(replace-mesa
                         (make-home
                          #:host-slug "zephyrus-m16"
                          #:proxy %local-proxy
                          #:bluetooth? #t
                          #:clash-verge-autostart? #t
                          ;; Keep psst authentication windows on Intel Iris Xe
                          ;; (PCI 8086:46a6) without affecting other GPUI apps.
                          #:zed-device-id "46a6"
                          #:nvidia? #t
                          #:gpu-vendor "nvidia"
                          #:sway-host-conf
                          (repo-link "hosts/zephyrus-m16/sway/host.conf")
                          #:extra-services %zephyrus-home-extra-services))))))
     (bluetooth-system-services)
     (input-remapper-system-services)
     (gaomon-tablet-system-services)
     (modify-services (operating-system-user-services %base-spread-system)
       (elogind-service-type
        config =>
        (elogind-configuration
          (inherit config)
          (handle-power-key 'lock)))
       (greetd-service-type
        config =>
        (greetd-configuration
          (inherit config)
          (terminals
           (list (greetd-terminal-configuration
                   (terminal-vt "1")
                   (terminal-switch #t)
                   (default-session-command
                    (make-tuigreet-command #:battery? #t)))))))
       (ntp-service-type
        config =>
        (ntp-configuration
          (inherit config)
          (servers %zephyrus-ntp-servers)))
       (guix-service-type
        config =>
        (guix-configuration
          (inherit config)
          (http-proxy %local-proxy))))))))
