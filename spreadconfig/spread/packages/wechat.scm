;;; Personal Guix package: WeChat Linux amd64 .deb patched against Guix runtime
;;; libraries, using bubblewrap to expose /usr/bin/lsblk for stable device IDs.

(define-module (spread packages wechat)
  #:use-module (gnu packages audio)
  #:use-module (gnu packages base)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages compression)
  #:use-module (gnu packages cups)
  #:use-module (gnu packages debian)
  #:use-module (gnu packages elf)
  #:use-module (gnu packages fontutils)
  #:use-module (gnu packages freedesktop)
  #:use-module (gnu packages gcc)
  #:use-module (gnu packages gl)
  #:use-module (gnu packages glib)
  #:use-module (gnu packages gnome)
  #:use-module (gnu packages gtk)
  #:use-module (gnu packages kerberos)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages nss)
  #:use-module (gnu packages pciutils)
  #:use-module (gnu packages pulseaudio)
  #:use-module (gnu packages virtualization)
  #:use-module (gnu packages xdisorg)
  #:use-module (gnu packages xml)
  #:use-module (gnu packages xorg)
  #:use-module (guix build-system copy)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (wechat))

(define-public wechat
  (package
    (name "wechat")
    (version "4.1.13.29")
    (source
     (origin
       (method url-fetch)
       (uri (list "https://dldir1v6.qq.com/weixin/Universal/Linux/WeChatLinux_x86_64.deb"
                  "https://web.archive.org/web/20261120133510id_/https://dldir1v6.qq.com/weixin/Universal/Linux/WeChatLinux_x86_64.deb"))
       (file-name (string-append "WeChatLinux-" version "-x86_64.deb"))
       (sha256
        (base32 "02rvj6qcb18fa2waccarfd9983zr9qm72hgxqar5hshq45p1rcnm"))))
    (build-system copy-build-system)
    (arguments
     (list
      ;; Bundled optional Qt/VLC plugins may reference omitted libraries.
      #:validate-runpath? #f
      #:install-plan
      #~'(("release/opt/." "opt")
          ("release/usr/share/." "share"))
      #:phases
      #~(modify-phases %standard-phases
          (replace 'unpack
            (lambda* (#:key inputs source #:allow-other-keys)
              (invoke (search-input-file inputs "/bin/dpkg-deb")
                      "-x" source "release")))
          (add-after 'install 'patch-and-wrap
            (lambda* (#:key inputs outputs #:allow-other-keys)
              (let* ((out (assoc-ref outputs "out"))
                     (opt (string-append out "/opt/wechat"))
                     (wmpf (string-append opt "/RadiumWMPF/runtime"))
                     (patchelf (search-input-file inputs "/bin/patchelf"))
                     (loader (search-input-file inputs "/lib/ld-linux-x86-64.so.2"))
                     (bwrap (search-input-file inputs "/bin/bwrap"))
                     (lsblk (search-input-file inputs "/bin/lsblk"))
                     (runtime-lib-dirs
                      (list #$(file-append alsa-lib "/lib")
                            #$(file-append at-spi2-core "/lib")
                            #$(file-append bzip2 "/lib")
                            #$(file-append cairo "/lib")
                            #$(file-append cups "/lib")
                            #$(file-append dbus "/lib")
                            #$(file-append eudev "/lib")
                            #$(file-append expat "/lib")
                            #$(file-append fontconfig "/lib")
                            #$(file-append freetype "/lib")
                            (string-append #$gcc:lib "/lib")
                            #$(file-append gdk-pixbuf "/lib")
                            #$(file-append glib "/lib")
                            #$(file-append glibc "/lib")
                            #$(file-append gtk+ "/lib")
                            #$(file-append harfbuzz "/lib")
                            #$(file-append jack-2 "/lib")
                            #$(file-append libdrm "/lib")
                            #$(file-append libglvnd "/lib")
                            #$(file-append libice "/lib")
                            #$(file-append libsecret "/lib")
                            #$(file-append libsm "/lib")
                            #$(file-append libx11 "/lib")
                            #$(file-append libxcb "/lib")
                            #$(file-append libxcomposite "/lib")
                            #$(file-append libxcursor "/lib")
                            #$(file-append libxdamage "/lib")
                            #$(file-append libxext "/lib")
                            #$(file-append libxfixes "/lib")
                            #$(file-append libxkbcommon "/lib")
                            #$(file-append libxrandr "/lib")
                            #$(file-append libxrender "/lib")
                            #$(file-append libxtst "/lib")
                            #$(file-append mesa "/lib")
                            #$(file-append mit-krb5 "/lib")
                            #$(file-append nspr "/lib")
                            (string-append #$(file-append nss "/lib") "/nss")
                            #$(file-append pango "/lib")
                            #$(file-append pciutils "/lib")
                            #$(file-append pipewire "/lib")
                            #$(file-append pulseaudio "/lib")
                            #$(file-append wayland "/lib")
                            #$(file-append xcb-util "/lib")
                            #$(file-append xcb-util-image "/lib")
                            #$(file-append xcb-util-keysyms "/lib")
                            #$(file-append xcb-util-renderutil "/lib")
                            #$(file-append xcb-util-wm "/lib")
                            #$(file-append zlib "/lib")))
                     (base-rpath (string-join (cons opt runtime-lib-dirs) ":"))
                     (wmpf-rpath (string-join (cons* wmpf opt runtime-lib-dirs) ":")))
                (for-each (lambda (file)
                            (when (not (eq? (stat:type (lstat file)) 'symlink))
                              (chmod file (logior (stat:perms (lstat file)) #o200))))
                          (find-files opt #:directories? #t))
                (for-each
                 (lambda (file)
                   (when (and (eq? (stat:type (lstat file)) 'regular)
                              (elf-file? file))
                     (let ((perms (stat:perms (lstat file)))
                           (rpath (if (string-prefix? wmpf file)
                                      wmpf-rpath
                                      base-rpath)))
                       (chmod file (logior perms #o200))
                       (when (zero? (system* patchelf "--print-needed" file))
                         (when (zero? (system* patchelf "--print-interpreter" file))
                           (invoke patchelf "--set-interpreter" loader file))
                         (invoke patchelf "--set-rpath" rpath file))
                       (chmod file perms))))
                 (find-files opt))
                ;; Match nixpkgs WeChatAppEx fixes: ANGLE needs libGL/libEGL
                ;; and WMPF requires its own bundled libffmpeg.so ABI.
                (let ((appex (string-append wmpf "/WeChatAppEx")))
                  (when (file-exists? appex)
                    (chmod appex #o755)
                    (invoke patchelf
                            "--add-needed" #$(file-append libglvnd "/lib/libGL.so.1")
                            "--add-needed" #$(file-append libglvnd "/lib/libEGL.so.1")
                            "--replace-needed" "libffmpeg.so"
                            (string-append wmpf "/libffmpeg.so")
                            appex)
                    (chmod appex #o555)))
                ;; Fix upstream desktop files.
                (let ((desktop (string-append out "/share/applications/wechat.desktop"))
                      (appex-desktop (string-append out "/share/applications/com.tencent.wechatappex.desktop")))
                  (when (file-exists? desktop)
                    (chmod desktop #o644)
                    (substitute* desktop
                      (("/usr/bin/wechat") "wechat")
                      (("^Icon=[^\r\n]*") "Icon=wechat")))
                  (when (file-exists? appex-desktop)
                    (chmod appex-desktop #o644)
                    (substitute* appex-desktop
                      (("/opt/wechat/RadiumWMPF/runtime/WeChatAppEx")
                       (string-append wmpf "/WeChatAppEx")))))
                ;; Launcher script: bind /usr/bin/lsblk via bwrap and set Qt/XKB/Wayland env.
                (mkdir-p (string-append out "/bin"))
                (let ((wrapper (string-append out "/bin/wechat")))
                  (call-with-output-file wrapper
                    (lambda (port)
                      (format port "#!~a~%"
                              (search-input-file inputs "/bin/sh"))
                      (format port "export PATH=\"$PATH:~a:~a:~a:~a\"~%"
                              #$(file-append dbus "/bin")
                              (string-append #$glib:bin "/bin")
                              #$(file-append which "/bin")
                              #$(file-append xdg-utils "/bin"))
                      (format port "export GIO_EXTRA_MODULES=\"~a${GIO_EXTRA_MODULES:+:$GIO_EXTRA_MODULES}\"~%"
                              #$(file-append glib-networking "/lib/gio/modules"))
                      (format port "export XDG_DATA_DIRS=\"~a:~a:~a${XDG_DATA_DIRS:+:$XDG_DATA_DIRS}\"~%"
                              #$(file-append gtk+ "/share")
                              #$(file-append gsettings-desktop-schemas "/share")
                              #$(file-append hicolor-icon-theme "/share"))
                      (format port "export XKB_CONFIG_ROOT=~s~%"
                              #$(file-append xkeyboard-config "/share/X11/xkb"))
                      (format port "export XLOCALEDIR=~s~%"
                              #$(file-append libx11 "/share/X11/locale"))
                      (format port
                              "if [ -z \"${FONTCONFIG_FILE:-}\" ]; then
  for fc in \"$HOME/.guix-home/profile/etc/fonts/fonts.conf\" ~s; do
    if [ -f \"$fc\" ]; then export FONTCONFIG_FILE=\"$fc\"; break; fi
  done
fi~%"
                              #$(file-append fontconfig "/etc/fonts/fonts.conf"))
                      (display
                       "export QT_AUTO_SCREEN_SCALE_FACTOR=\"${QT_AUTO_SCREEN_SCALE_FACTOR:-1}\"
if [ -z \"${QT_QPA_PLATFORM:-}\" ]; then
  if [ -n \"${WAYLAND_DISPLAY:-}\" ] || [ \"${XDG_SESSION_TYPE:-}\" = wayland ]; then
    export QT_QPA_PLATFORM=wayland
  else
    export QT_QPA_PLATFORM=xcb
  fi
fi
case \"${QT_QPA_PLATFORM}\" in
  wayland*)
    export QT_IM_MODULE=\"${QT_IM_MODULE:-text-input-unstable-v3}\"
    ;;
  xcb*)
    case \"${XMODIFIERS:-}\" in
      *@im=fcitx*)
        export QT_IM_MODULE=\"${QT_IM_MODULE:-fcitx}\"
        export GTK_IM_MODULE=\"${GTK_IM_MODULE:-fcitx}\"
        ;;
    esac
    ;;
esac\n"
                       port)
                      (format port
                              "exec ~s --dev-bind /dev /dev --proc /proc --ro-bind /gnu /gnu --ro-bind /etc /etc --ro-bind-try /bin /bin --ro-bind-try /usr/bin/env /usr/bin/env --ro-bind /sys /sys --bind /home /home --bind /run /run --bind /tmp /tmp --bind /var /var --bind-try /media /media --bind-try /mnt /mnt --ro-bind ~s /usr/bin/lsblk -- ~s \"$@\"~%"
                              bwrap lsblk (string-append opt "/wechat"))))
                  (chmod wrapper #o555)))))
          (delete 'strip))))
    (native-inputs (list dpkg patchelf))
    (inputs
     (list alsa-lib
           at-spi2-core
           bash-minimal
           bubblewrap
           bzip2
           cairo
           cups
           dbus
           eudev
           expat
           fontconfig
           freetype
           (list gcc "lib")
           gdk-pixbuf
           glib
           (list glib "bin")
           glib-networking
           glibc
           gsettings-desktop-schemas
           gtk+
           harfbuzz
           hicolor-icon-theme
           jack-2
           libdrm
           libglvnd
           libice
           libsecret
           libsm
           libx11
           libxcb
           libxcomposite
           libxcursor
           libxdamage
           libxext
           libxfixes
           libxkbcommon
           libxrandr
           libxrender
           libxtst
           mesa
           mit-krb5
           nspr
           nss
           pango
           pciutils
           pipewire
           pulseaudio
           util-linux
           wayland
           which
           xcb-util
           xcb-util-image
           xcb-util-keysyms
           xcb-util-renderutil
           xcb-util-wm
           xdg-utils
           xkeyboard-config
           zlib))
    (supported-systems '("x86_64-linux"))
    (home-page "https://linux.weixin.qq.com/en")
    (synopsis "WeChat messaging and calling desktop client")
    (description
     "WeChat messaging and calling application packaged from the official
Linux amd64 release.")
    (license (license:non-copyleft "https://www.wechat.com/en/service_terms.html"))))
