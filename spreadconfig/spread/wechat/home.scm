;;; WeChat Guix Home layer (text-input-v3 launcher desktop override).
;;; Note: NixOS also opens TCP 8015 on private IPv4 subnets for LAN chat-history
;;; imports; add that rule if a blocking host firewall is enabled in Stage 5.

(define-module (spread wechat home)
  #:use-module (gnu home services)
  #:use-module (guix gexp)
  #:use-module (spread files)
  #:use-module (spread packages wechat)
  #:export (wechat-home-services))

(define (wechat-home-services)
  (list
   (simple-service 'spread-wechat-package
                   home-profile-service-type
                   (list wechat))
   (simple-service 'spread-wechat-desktop
                   home-files-service-type
                   `((".local/share/applications/wechat.desktop"
                      ,(plain-file
                        "wechat.desktop"
                        (string-append
                         "[Desktop Entry]\n"
                         "Type=Application\n"
                         "Name=wechat\n"
                         "Exec=" %repo-runtime-dir "/spread/wechat/start_wechat.sh\n"
                         "Icon=wechat\n"
                         "Terminal=false\n"
                         "Categories=Utility;\n")))))))
