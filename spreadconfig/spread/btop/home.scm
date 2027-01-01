;;; Btop feature — Guix Home layer (repo-link on VM, GPU config on bare metal).

(define-module (spread btop home)
  #:use-module (gnu home services)
  #:use-module (gnu packages admin)
  #:use-module (guix gexp)
  #:use-module (spread files)
  #:export (btop-home-services))

(define* (btop-home-services #:key (gpu-vendor #f))
  (list
   (simple-service 'spread-btop-package
                   home-profile-service-type
                   (list btop))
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
