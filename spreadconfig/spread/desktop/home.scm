;;; Wayland session plumbing Guix Home layer: user D-Bus, PipeWire + WirePlumber,
;;; XDG Desktop Portals, user directories, MIME defaults, GTK/Cursor/Qt theme
;;; settings, power actions, and audio device switcher.

(define-module (spread desktop home)
  #:use-module (gnu home services)
  #:use-module (gnu home services desktop)
  #:use-module (gnu home services sound)
  #:use-module (gnu packages freedesktop)
  #:use-module (gnu packages gl)
  #:use-module (gnu packages glib)
  #:use-module (gnu packages gnome)
  #:use-module (gnu packages python)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:use-module (ice-9 match)
  #:use-module (srfi srfi-1)
  #:use-module (spread files)
  #:use-module (spread theme)
  #:export (home-mimeapps-service-type
            desktop-home-services))

(define (mimeapps-config-files associations)
  `(("mimeapps.list"
     ,(plain-file
       "mimeapps.list"
       (string-append
        "[Default Applications]\n"
        (string-join
         (map (match-lambda
                ((mime . desktop)
                 (string-append mime "=" desktop)))
              (sort associations
                    (lambda (a b) (string<? (car a) (car b)))))
         "\n")
        "\n")))))

(define home-mimeapps-service-type
  (service-type
    (name 'home-mimeapps)
    (extensions
     (list (service-extension home-xdg-configuration-files-service-type
                              mimeapps-config-files)))
    (compose concatenate)
    (extend append)
    (default-value '())
    (description
     "Generate @file{~/.config/mimeapps.list} from per-application default
MIME associations.")))

(define %gtk-settings-ini
  (plain-file
   "gtk-settings.ini"
   (string-append
    "[Settings]\n"
    "gtk-application-prefer-dark-theme=1\n"
    "gtk-cursor-theme-name=Adwaita\n"
    "gtk-cursor-theme-size=36\n"
    "gtk-font-name=" font-sans " 12\n")))

(define %xdg-user-dirs
  '(("XDG_DESKTOP_DIR"     . "Desktop")
    ("XDG_DOCUMENTS_DIR"   . "Documents")
    ("XDG_DOWNLOAD_DIR"    . "Downloads")
    ("XDG_MUSIC_DIR"       . "Music")
    ("XDG_PICTURES_DIR"    . "Pictures")
    ("XDG_PUBLICSHARE_DIR" . "Public")
    ("XDG_TEMPLATES_DIR"   . "Templates")
    ("XDG_VIDEOS_DIR"      . "Videos")
    ("XDG_LIB_DIR"         . "Lib")
    ("XDG_WORKSPACE_DIR"   . "workspaces")
    ("XDG_TEMP_DIR"        . "temp")
    ("XDG_APP_DIR"         . "app")))

(define (session-action-desktop filename name command)
  `(,(string-append ".local/share/applications/" filename)
    ,(plain-file
      filename
      (string-append
       "[Desktop Entry]\n"
       "Name=" name "\n"
       "Type=Application\n"
       "Exec=" command "\n"))))

(define (desktop-home-services)
  (list
   (service home-dbus-service-type)
   (service home-pipewire-service-type)
   (service home-mimeapps-service-type)
   (simple-service 'spread-desktop-packages
                   home-profile-service-type
                   (list dbus
                         dconf
                         desktop-file-utils
                         mesa
                         shared-mime-info
                         xdg-desktop-portal
                         xdg-desktop-portal-wlr
                         xdg-user-dirs
                         xdg-utils))
   (simple-service 'spread-desktop-env
                   home-environment-variables-service-type
                   (append
                    (map (match-lambda
                           ((var . dir)
                            (cons var (string-append "$HOME/" dir))))
                         %xdg-user-dirs)
                    '(("QT_QPA_PLATFORM"           . "wayland;xcb")
                      ("QT_ENABLE_HIGHDPI_SCALING" . "1")
                      ("QT_QPA_PLATFORMTHEME"      . "xdgdesktopportal"))))
   (simple-service 'spread-desktop-xdg-config
                   home-xdg-configuration-files-service-type
                   `(("xdg-desktop-portal/portals.conf"
                      ,(plain-file
                        "portals.conf"
                        (string-append
                         "[preferred]\n"
                         "default=none\n"
                         "org.freedesktop.impl.portal.Screenshot=wlr\n"
                         "org.freedesktop.impl.portal.ScreenCast=wlr\n"
                         "org.freedesktop.impl.portal.Settings=darkman\n"
                         "org.freedesktop.impl.portal.FileChooser=termfilechooser\n"
                         "org.freedesktop.impl.portal.Secret=pass-secret-portal\n")))
                     ("user-dirs.dirs"
                      ,(plain-file
                        "user-dirs.dirs"
                        (string-append
                         (string-join
                          (map (match-lambda
                                 ((var . dir)
                                  (string-append var "=\"$HOME/" dir "\"")))
                               %xdg-user-dirs)
                          "\n")
                         "\n")))
                     ("gtk-3.0/settings.ini" ,%gtk-settings-ini)
                     ("gtk-4.0/settings.ini" ,%gtk-settings-ini)))
   (simple-service 'spread-desktop-files
                   home-files-service-type
                   (list
                    `(".icons/default/index.theme"
                      ,(plain-file
                        "cursor-index.theme"
                        "[Icon Theme]\nInherits=Adwaita\n"))
                    (session-action-desktop "shutdown.desktop"
                                            "Shutdown"
                                            "loginctl poweroff")
                    (session-action-desktop "reboot.desktop"
                                            "Reboot"
                                            "loginctl reboot")
                    (session-action-desktop "sleep.desktop"
                                            "Sleep"
                                            "loginctl sleep")
                    (session-action-desktop "suspend.desktop"
                                            "Suspend"
                                            "loginctl suspend")
                    `(".local/share/applications/change_audio.desktop"
                      ,(mixed-text-file
                        "change_audio.desktop"
                        "[Desktop Entry]\n"
                        "Name=Change Audio Device\n"
                        "Type=Application\n"
                        "Exec=" python "/bin/python3 -B "
                        %repo-runtime-dir "/spread/desktop/change_audio.py\n"
                        "Categories=AudioVideo;Utility;\n"))))
   (simple-service 'spread-desktop-user-dirs
                   home-activation-service-type
                   (with-imported-modules '((guix build utils))
                     #~(let* ((mkdir-p (@ (guix build utils) mkdir-p))
                              (home (or (let ((v (getenv "HOME")))
                                          (and v (not (string-null? v)) v))
                                        (passwd:dir (getpwuid (getuid))))))
                         (for-each
                          (lambda (dir)
                            (mkdir-p (string-append home "/" dir)))
                          '#$(map cdr %xdg-user-dirs)))))))
