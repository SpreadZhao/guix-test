;;; Btop feature: Guix Home layer (repo-link on VM, GPU config on bare metal).

(define-module (spread btop home)
  #:use-module (gnu home services)
  #:use-module (gnu packages admin)
  #:use-module (gnu packages bash)
  #:use-module (guix build-system trivial)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (nongnu packages nvidia)
  #:use-module (spread files)
  #:export (btop-home-services))

;; btop loads libnvidia-ml.so.1 via dlopen() at runtime and Guix has no global
;; NVIDIA library search path; expose nvidia-driver/lib only to btop.
(define btop-nvidia
  (package
    (inherit btop)
    (name "btop-nvidia")
    (source #f)
    (build-system trivial-build-system)
    (arguments
     (list
      #:modules '((guix build utils))
      #:builder
      #~(begin
          (use-modules (guix build utils))
          (let* ((bash #$(this-package-input "bash-minimal"))
                 (base #$(this-package-input "btop"))
                 (nv #$(this-package-input "nvidia-driver"))
                 (exe (string-append #$output "/bin/btop"))
                 (desktop (string-append #$output
                                         "/share/applications/btop.desktop")))
            (mkdir-p (dirname exe))
            (call-with-output-file exe
              (lambda (port)
                (format port
                        "#!~a/bin/sh~%export LD_LIBRARY_PATH=\"~a/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}\"~%exec ~a/bin/btop \"$@\"~%"
                        bash nv base)))
            (chmod exe #o555)
            (when (file-exists? (string-append base "/share"))
              (copy-recursively (string-append base "/share")
                                (string-append #$output "/share")))
            (when (file-exists? desktop)
              (chmod desktop #o644)
              (substitute* desktop
                (("^Exec=.*") (string-append "Exec=" exe))))))))
    (native-inputs '())
    (inputs
     (list bash-minimal
           btop
           nvidia-driver))))

(define* (btop-home-services #:key (gpu-vendor #f))
  (list
   (simple-service 'spread-btop-package
                   home-profile-service-type
                   (list (if (equal? gpu-vendor "nvidia")
                             btop-nvidia
                             btop)))
   (simple-service 'spread-btop-config
                   home-xdg-configuration-files-service-type
                   `(("btop/btop.conf"
                      ,(if gpu-vendor
                           (plain-file
                            "btop.conf"
                            (string-append
                             "theme_background = False\n"
                             "vim_keys = True\n"
                             "save_config_on_exit = False\n"
                             "shown_boxes = \"cpu mem net proc gpu0\"\n"
                             "shown_gpus = \"" gpu-vendor "\"\n"
                             "show_gpu_info = \"On\"\n"))
                           (repo-link "spread/btop/btop.conf")))))))
