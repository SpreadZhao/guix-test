;;; scrcpy Android remote display/control Guix Home layer.

(define-module (spread scrcpy home)
  #:use-module (gnu home services)
  #:use-module (guix gexp)
  #:use-module (spread packages scrcpy)
  #:export (scrcpy-home-services))

(define (scrcpy-home-services)
  (list
   (simple-service 'spread-scrcpy-package
                   home-profile-service-type
                   (list scrcpy))
   (simple-service 'spread-scrcpy-desktop
                   home-files-service-type
                   `((".local/share/applications/scrcpy.desktop"
                      ,(plain-file
                        "scrcpy.desktop"
                        "[Desktop Entry]
Type=Application
Name=scrcpy
GenericName=Android Remote Control
Comment=Display and control your Android device
Exec=/bin/sh -c \"\\\\$SHELL -i -c 'scrcpy --render-driver=opengl'\"
Icon=scrcpy
Categories=Utility;RemoteAccess;
StartupNotify=false
Keywords=adb;android;screen;mirroring;display;control;phone;device;
"))
                     (".local/share/applications/scrcpy-console.desktop"
                      ,(mixed-text-file
                        "scrcpy-console.desktop"
                        "[Desktop Entry]\n"
                        "Type=Application\n"
                        "Name=scrcpy (console)\n"
                        "Exec=" scrcpy "/bin/scrcpy\n"
                        "Icon=scrcpy\n"
                        "Terminal=true\n"
                        "Hidden=true\n"))))))
