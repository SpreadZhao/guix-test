;;; lf file manager Guix Home layer (trash-cli, desktop entry, FileChooser
;;; portal via xdg-desktop-portal-termfilechooser, and D-Bus FileManager1).

(define-module (spread lf home)
  #:use-module (gnu home services)
  #:use-module (gnu packages disk)
  #:use-module (gnu packages freedesktop)
  #:use-module (gnu packages shellutils)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:use-module (spread desktop home)
  #:use-module (spread files)
  #:use-module (spread packages filemanager-dbus)
  #:export (lf-home-services))

(define (lf-home-services)
  (list
   (simple-service 'spread-lf-packages
                   home-profile-service-type
                   (list lf
                         trash-cli
                         xdg-desktop-portal-termfilechooser
                         org-freedesktop-filemanager1-common))
   (simple-service 'spread-lf-config
                   home-xdg-configuration-files-service-type
                   `(("lf/lfrc"   ,(repo-link "spread/lf/lfrc"))
                     ("lf/colors" ,(repo-link "spread/lf/colors"))
                     ("lf/icons"  ,(repo-link "spread/lf/icons"))
                     ("xdg-desktop-portal-termfilechooser/config"
                      ,(plain-file
                        "termfilechooser-config"
                        (string-append
                         "[filechooser]\n"
                         "cmd=" %repo-runtime-dir "/spread/lf/lf-wrapper.sh\n"
                         "create_help_file=0\n"
                         "default_dir=$HOME\n"
                         "open_mode=suggested\n"
                         "save_mode=suggested\n")))
                     ("org.freedesktop.FileManager1.common/config"
                      ,(plain-file
                        "filemanager1-config"
                        (string-append
                         "cmd=\"" %repo-runtime-dir "/spread/lf/lf-wrapper-dbus.sh\"\n")))))
   (simple-service 'spread-lf-desktop
                   home-files-service-type
                   `((".local/share/applications/lf.desktop"
                      ,(plain-file
                        "lf.desktop"
                        (string-append
                         "[Desktop Entry]\n"
                         "Name=lf\n"
                         "Comment=Launches the lf file manager\n"
                         "Exec=" %repo-runtime-dir "/spread/lf/lf-desktop-launch %U\n"
                         "Icon=utilities-terminal\n"
                         "Terminal=false\n"
                         "Type=Application\n"
                         "Categories=System;FileTools;FileManager;\n"
                         "MimeType=inode/directory;\n"
                         "StartupNotify=false\n"
                         "TryExec=lf\n")))))
   (simple-service 'spread-lf-mime
                   home-mimeapps-service-type
                   '(("inode/directory" . "lf.desktop")))))
