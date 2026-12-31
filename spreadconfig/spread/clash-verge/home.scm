;;; Clash Verge Rev proxy client Guix Home layer.

(define-module (spread clash-verge home)
  #:use-module (gnu home services)
  #:use-module (guix gexp)
  #:use-module (spread desktop home)
  #:use-module (spread packages clash-verge-rev)
  #:export (clash-verge-home-services))

(define* (clash-verge-home-services #:key (autostart? #t))
  (append
   (list
    (simple-service 'spread-clash-verge-package
                    home-profile-service-type
                    (list clash-verge-rev))
    (simple-service 'spread-clash-verge-mimeapps
                    home-mimeapps-service-type
                    '(("x-scheme-handler/clash" . "clash-verge.desktop"))))
   (if autostart?
       (list
        (simple-service 'spread-clash-verge-autostart
                        home-xdg-configuration-files-service-type
                        `(("autostart/clash-verge.desktop"
                           ,(file-append clash-verge-rev
                                         "/share/applications/clash-verge.desktop")))))
       '())))
