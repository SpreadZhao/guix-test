;;; Feishu Guix Home layer (Wayland IME desktop override + URI scheme handlers).

(define-module (spread feishu home)
  #:use-module (gnu home services)
  #:use-module (guix gexp)
  #:use-module (spread desktop home)
  #:use-module (spread packages feishu)
  #:export (feishu-home-services))

(define %feishu-uri-schemes
  '("x-scheme-handler/feishu"
    "x-scheme-handler/feishu-open"
    "x-scheme-handler/lark"
    "x-scheme-handler/x-feishu"))

(define (feishu-home-services)
  (list
   (simple-service 'spread-feishu-package
                   home-profile-service-type
                   (list feishu))
   (simple-service 'spread-feishu-desktop
                   home-files-service-type
                   `((".local/share/applications/bytedance-feishu.desktop"
                      ,(mixed-text-file
                        "bytedance-feishu.desktop"
                        "[Desktop Entry]\n"
                        "Type=Application\n"
                        "Name=Feishu\n"
                        "Name[zh_CN]=飞书\n"
                        "Exec=" feishu "/bin/bytedance-feishu --ozone-platform=wayland --enable-wayland-ime --wayland-text-input-version=3 %U\n"
                        "Icon=bytedance-feishu\n"
                        "Categories=Office;\n"
                        "MimeType=message/rfc822;"
                        (string-join %feishu-uri-schemes ";") ";\n"
                        "StartupNotify=true\n"
                        "X-KDE-DBUS-Restricted-Interfaces=org.kde.kwin.Screenshot,org.kde.KWin.ScreenShot2\n"))))
   (simple-service 'spread-feishu-mimeapps
                   home-mimeapps-service-type
                   (map (lambda (scheme)
                          (cons scheme "bytedance-feishu.desktop"))
                        %feishu-uri-schemes))))
