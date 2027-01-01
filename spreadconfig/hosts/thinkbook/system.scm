;;; Host configuration for Lenovo ThinkBook (AMD CPU + AMD iGPU laptop).

(use-modules (gnu)
             (gnu packages linux)
             (gnu packages rocm)
             (gnu services desktop)
             (gnu services guix)
             (gnu services linux)
             (gnu services pm)
             (spread bluetooth system)
             (spread files)
             (spread greetd system)
             (spread home)
             (spread lact system)
             (spread system))

(define %local-proxy "http://127.0.0.1:7897")

(operating-system
  (inherit %base-spread-system)
  (host-name "thinkbook")

  ;; Include early amdgpu KMS alongside NVMe/USB/SD-card initrd drivers.
  (initrd-modules
   (append '("nvme"
             "xhci_pci"
             "thunderbolt"
             "usbhid"
             "usb_storage"
             "sd_mod"
             "rtsx_pci_sdmmc"
             "amdgpu")
           (operating-system-initrd-modules %base-spread-system)))

  (kernel-arguments
   (cons "video=efifb:auto"
         (operating-system-user-kernel-arguments %base-spread-system)))

  ;; Reuse current bare-metal partition UUIDs (ESP mounted at /boot/efi for
  ;; Guix GRUB EFI; verify with `lsblk -f` before bare-metal installation).
  (file-systems
   (cons* (file-system
            (mount-point "/")
            (device (uuid "480e7e2e-cf27-422e-80bc-9c2b5f834a25" 'ext4))
            (type "ext4"))
          (file-system
            (mount-point "/boot/efi")
            (device (uuid "E6D6-3F42" 'fat32))
            (type "vfat")
            (options "fmask=0077,dmask=0077"))
          %base-file-systems))

  ;; Expose AMD ROCm OpenCL runtime and tlp-stat alongside base system utilities.
  (packages
   (cons* rocm-opencl-runtime
          tlp
          (operating-system-packages %base-spread-system)))

  (services
   (append
    (list (simple-service 'thinkbook-kernel-modules
                          kernel-module-loader-service-type
                          '("kvm-amd"))
          (simple-service 'thinkbook-rocm-opencl-icd
                          etc-service-type
                          `(("OpenCL/vendors/amdocl64.icd"
                             ,(file-append rocm-opencl-runtime
                                           "/etc/OpenCL/vendors/amdocl64.icd"))))
          ;; On Lenovo ThinkBook firmware, 0/1 toggles battery conservation mode.
          (service tlp-service-type
                   (tlp-configuration
                     (start-charge-thresh-bat0 0)
                     (stop-charge-thresh-bat0 1)))
          (service guix-home-service-type
                   `(("spreadzhao"
                      ,(make-home
                        #:host-slug "thinkbook"
                        #:proxy %local-proxy
                        #:bluetooth? #t
                        #:clash-verge-autostart? #t
                        #:gpu-vendor "amd"
                        #:sway-host-conf
                        (repo-link "hosts/thinkbook/sway/host.conf"))))))
    (bluetooth-system-services)
    (lact-system-services)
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
      (guix-service-type
       config =>
       (guix-configuration
         (inherit config)
         (http-proxy %local-proxy)))))))
