;;; Personal Guix package: Feishu (Lark) Linux amd64 .deb patched against Guix
;;; GTK3/Electron/Chromium runtime libraries.

(define-module (spread packages feishu)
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
  #:use-module (gnu packages gnupg)
  #:use-module (gnu packages gtk)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages nss)
  #:use-module (gnu packages pciutils)
  #:use-module (gnu packages pulseaudio)
  #:use-module (gnu packages tls)
  #:use-module (gnu packages xdisorg)
  #:use-module (gnu packages xml)
  #:use-module (gnu packages xorg)
  #:use-module (guix build-system copy)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (feishu))

(define-public feishu
  (package
    (name "feishu")
    (version "7.66.11")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://sf3-cn.feishucdn.com/obj/ee-appcenter/6e3610b5/Feishu-linux_x64-"
             version ".deb"))
       (sha256
        (base32 "0cgxrhscaq6ng2rn7jgf11z9mw1iw7ip3ksqjyxq7k5k5ln0skyw"))))
    (build-system copy-build-system)
    (arguments
     (list
      ;; Bundled chrome-sandbox and some optional plugins are unused.
      #:validate-runpath? #f
      #:install-plan
      #~'(("release/opt/." "opt")
          ("release/usr/share/." "share"))
      #:phases
      #~(modify-phases %standard-phases
          (replace 'unpack
            (lambda* (#:key inputs source #:allow-other-keys)
              ;; The .deb contains a setuid chrome-sandbox, so extract via
              ;; dpkg-deb --fsys-tarfile piped into tar without preserving owner/mode.
              (mkdir-p "release")
              (let ((dpkg-deb (search-input-file inputs "/bin/dpkg-deb"))
                    (tar (search-input-file inputs "/bin/tar")))
                (invoke (search-input-file inputs "/bin/sh")
                        "-c"
                        (string-append
                         "\"" dpkg-deb "\" --fsys-tarfile \"" source "\""
                         " | \"" tar "\" -x --no-same-owner --no-same-permissions -C release")))))
          (add-after 'install 'patch-and-wrap
            (lambda* (#:key inputs outputs #:allow-other-keys)
              (let* ((out (assoc-ref outputs "out"))
                     (base (string-append out "/opt/bytedance/feishu"))
                     (patchelf (search-input-file inputs "/bin/patchelf"))
                     (loader (search-input-file inputs "/lib/ld-linux-x86-64.so.2"))
                     (runtime-lib-dirs
                      (list #$(file-append alsa-lib "/lib")
                            #$(file-append at-spi2-core "/lib")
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
                            #$(file-append gnutls "/lib")
                            #$(file-append gtk+ "/lib")
                            #$(file-append libappindicator "/lib")
                            #$(file-append libdrm "/lib")
                            #$(file-append libgcrypt "/lib")
                            #$(file-append libnotify "/lib")
                            #$(file-append libx11 "/lib")
                            #$(file-append libxcb "/lib")
                            #$(file-append libxcomposite "/lib")
                            #$(file-append libxcursor "/lib")
                            #$(file-append libxdamage "/lib")
                            #$(file-append libxext "/lib")
                            #$(file-append libxfixes "/lib")
                            #$(file-append libxi "/lib")
                            #$(file-append libxkbcommon "/lib")
                            #$(file-append libxkbfile "/lib")
                            #$(file-append libxrandr "/lib")
                            #$(file-append libxrender "/lib")
                            #$(file-append libxscrnsaver "/lib")
                            #$(file-append libxshmfence "/lib")
                            #$(file-append libxtst "/lib")
                            #$(file-append mesa "/lib")
                            #$(file-append nspr "/lib")
                            (string-append #$(file-append nss "/lib") "/nss")
                            #$(file-append pango "/lib")
                            #$(file-append pciutils "/lib")
                            #$(file-append pipewire "/lib")
                            #$(file-append pixman "/lib")
                            #$(file-append pulseaudio "/lib")
                            (string-append #$util-linux:lib "/lib")
                            #$(file-append wayland "/lib")
                            #$(file-append zlib "/lib")))
                     (bundled-lib-dirs
                      (filter file-exists?
                              (list base
                                    (string-append base "/lib")
                                    (string-append base "/vulcan"))))
                     (rpath (string-join (append bundled-lib-dirs runtime-lib-dirs) ":")))
                (for-each (lambda (file)
                            (when (not (eq? (stat:type (lstat file)) 'symlink))
                              (chmod file (logior (stat:perms (lstat file)) #o200))))
                          (find-files base #:directories? #t))
                ;; Patch dynamic ELFs under opt/bytedance/feishu.
                (for-each
                 (lambda (file)
                   (when (and (eq? (stat:type (lstat file)) 'regular)
                              (elf-file? file)
                              (not (string-suffix? "/chrome-sandbox" file)))
                     (let ((perms (stat:perms (lstat file))))
                       (chmod file (logior perms #o200))
                       (when (zero? (system* patchelf "--print-needed" file))
                         (when (zero? (system* patchelf "--print-interpreter" file))
                           (invoke patchelf "--set-interpreter" loader file))
                         (invoke patchelf "--set-rpath" rpath file))
                       (chmod file perms))))
                 (find-files base))
                ;; Inject FONTCONFIG_FILE into the upstream launcher script so
                ;; CEF/Electron uses the user's Guix Home fontconfig file.
                (let ((launcher (string-append base "/bytedance-feishu")))
                  (substitute* launcher
                    (("^#![^\r\n]*")
                     (string-append
                      "#!" (search-input-file inputs "/bin/bash") "\n"
                      "if [ -z \"${FONTCONFIG_FILE:-}\" ]; then\n"
                      "  for fc in \"$HOME/.guix-home/profile/etc/fonts/fonts.conf\" "
                      "\"" #$(file-append fontconfig "/etc/fonts/fonts.conf") "\"; do\n"
                      "    if [ -f \"$fc\" ]; then export FONTCONFIG_FILE=\"$fc\"; break; fi\n"
                      "  done\n"
                      "fi")))
                  (chmod launcher #o555))
                ;; Wrap feishu and vulcan binaries.
                (for-each
                 (lambda (exe)
                   (when (file-exists? exe)
                     (chmod exe #o555)
                     (wrap-program exe
                       `("LD_LIBRARY_PATH" ":" prefix (,rpath))
                       `("GIO_EXTRA_MODULES" ":" prefix
                         (,(string-append #$glib-networking "/lib/gio/modules")))
                       `("XDG_DATA_DIRS" ":" prefix
                         (,(string-append #$gtk+ "/share")
                          ,(string-append #$gsettings-desktop-schemas "/share")
                          ,(string-append #$hicolor-icon-theme "/share"))))))
                 (list (string-append base "/feishu")
                       (string-append base "/vulcan/vulcan")))
                ;; Install hicolor icons.
                (for-each
                 (lambda (size)
                   (let ((logo (string-append base "/product_logo_" size ".png"))
                         (dir (string-append out "/share/icons/hicolor/"
                                             size "x" size "/apps")))
                     (when (file-exists? logo)
                       (mkdir-p dir)
                       (symlink logo (string-append dir "/bytedance-feishu.png")))))
                 '("16" "24" "32" "48" "64" "128" "256"))
                ;; Fix desktop file Exec path and expose bin/bytedance-feishu.
                (let ((desktop (string-append out "/share/applications/bytedance-feishu.desktop")))
                  (when (file-exists? desktop)
                    (chmod desktop #o644)
                    (substitute* desktop
                      (("/usr/bin/bytedance-feishu-stable")
                       (string-append out "/bin/bytedance-feishu")))))
                (mkdir-p (string-append out "/bin"))
                (symlink (string-append base "/bytedance-feishu")
                         (string-append out "/bin/bytedance-feishu")))))
          (delete 'strip))))
    (native-inputs (list dpkg patchelf))
    (inputs
     (list alsa-lib
           at-spi2-core
           bash-minimal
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
           glib-networking
           glibc
           gnutls
           gsettings-desktop-schemas
           gtk+
           hicolor-icon-theme
           libappindicator
           libdrm
           libgcrypt
           libnotify
           libx11
           libxcb
           libxcomposite
           libxcursor
           libxdamage
           libxext
           libxfixes
           libxi
           libxkbcommon
           libxkbfile
           libxrandr
           libxrender
           libxscrnsaver
           libxshmfence
           libxtst
           mesa
           nspr
           nss
           pango
           pciutils
           pipewire
           pixman
           pulseaudio
           (list util-linux "lib")
           wayland
           zlib))
    (supported-systems '("x86_64-linux"))
    (home-page "https://www.feishu.cn/en/")
    (synopsis "Collaboration and messaging desktop client")
    (description
     "Feishu (Lark) desktop collaboration suite packaged from the official
Linux amd64 release.")
    (license (license:non-copyleft "https://www.feishu.cn/terms"))))
