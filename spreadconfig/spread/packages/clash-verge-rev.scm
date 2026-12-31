;;; Personal Guix package: Clash Verge Rev (official amd64 .deb release patched
;;; against Guix GTK3/WebKitGTK/libsoup3 libraries).

(define-module (spread packages clash-verge-rev)
  #:use-module (gnu packages base)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages compression)
  #:use-module (gnu packages debian)
  #:use-module (gnu packages elf)
  #:use-module (gnu packages fontutils)
  #:use-module (gnu packages freedesktop)
  #:use-module (gnu packages gcc)
  #:use-module (gnu packages gl)
  #:use-module (gnu packages glib)
  #:use-module (gnu packages gnome)
  #:use-module (gnu packages gstreamer)
  #:use-module (gnu packages gtk)
  #:use-module (gnu packages webkit)
  #:use-module (gnu packages xdisorg)
  #:use-module (gnu packages xorg)
  #:use-module (guix build-system copy)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (clash-verge-rev))

(define-public clash-verge-rev
  (package
    (name "clash-verge-rev")
    (version "2.6.0")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/clash-verge-rev/clash-verge-rev/releases/download/v"
             version "/Clash.Verge_" version "_amd64.deb"))
       (sha256
        (base32 "0vbfskinvpn6pxzxlx8ia5wgqhvyafm5r6q6z6xw9l0zpfmpfbqb"))))
    (build-system copy-build-system)
    (arguments
     (list
      #:install-plan
      #~'(("release/usr/." "."))
      #:phases
      #~(modify-phases %standard-phases
          (replace 'unpack
            (lambda* (#:key inputs source #:allow-other-keys)
              (invoke (search-input-file inputs "/bin/dpkg-deb")
                      "-x" source "release")))
          (add-after 'install 'patch-and-wrap
            (lambda* (#:key inputs outputs #:allow-other-keys)
              (let* ((out (assoc-ref outputs "out"))
                     (patchelf (search-input-file inputs "/bin/patchelf"))
                     (loader (search-input-file inputs "/lib/ld-linux-x86-64.so.2"))
                     (runtime-lib-dirs
                      (list #$(file-append at-spi2-core "/lib")
                            #$(file-append cairo "/lib")
                            #$(file-append dbus "/lib")
                            #$(file-append fontconfig "/lib")
                            #$(file-append freetype "/lib")
                            (string-append #$gcc:lib "/lib")
                            #$(file-append gdk-pixbuf "/lib")
                            #$(file-append glib "/lib")
                            #$(file-append glibc "/lib")
                            #$(file-append gst-plugins-base "/lib")
                            #$(file-append gstreamer "/lib")
                            #$(file-append gtk+ "/lib")
                            #$(file-append harfbuzz "/lib")
                            #$(file-append libappindicator "/lib")
                            #$(file-append libdrm "/lib")
                            #$(file-append libsoup "/lib")
                            #$(file-append libx11 "/lib")
                            #$(file-append libxcb "/lib")
                            #$(file-append libxkbcommon "/lib")
                            #$(file-append mesa "/lib")
                            #$(file-append pango "/lib")
                            #$(file-append wayland "/lib")
                            #$(file-append webkitgtk-for-gtk3 "/lib")
                            #$(file-append zlib "/lib")))
                     (rpath (string-join runtime-lib-dirs ":")))
                (let ((old-desktop (string-append out "/share/applications/Clash Verge.desktop"))
                      (new-desktop (string-append out "/share/applications/clash-verge.desktop")))
                  (when (file-exists? old-desktop)
                    (rename-file old-desktop new-desktop)))
                (for-each
                 (lambda (file)
                   (when (and (eq? (stat:type (lstat file)) 'regular)
                              (elf-file? file))
                     (let ((perms (stat:perms (lstat file))))
                       (chmod file (logior perms #o200))
                       ;; Skip statically linked verge-mihomo binaries.
                       (when (zero? (system* patchelf "--print-needed" file))
                         (when (zero? (system* patchelf "--print-interpreter" file))
                           (invoke patchelf "--set-interpreter" loader file))
                         (invoke patchelf "--set-rpath" rpath file))
                       (chmod file perms))))
                 (append (find-files (string-append out "/bin"))
                         (find-files (string-append out "/lib"))))
                (wrap-program (string-append out "/bin/clash-verge")
                  `("PATH" ":" prefix (,(string-append #$glib:bin "/bin")))
                  `("GIO_EXTRA_MODULES" ":" prefix
                    (,(string-append #$glib-networking "/lib/gio/modules")))
                  `("XDG_DATA_DIRS" ":" prefix
                    (,(string-append #$gtk+ "/share")
                     ,(string-append #$gsettings-desktop-schemas "/share")
                     ,(string-append #$hicolor-icon-theme "/share")))
                  `("GST_PLUGIN_SYSTEM_PATH_1_0" ":" prefix
                    (,(string-append out "/lib/Clash Verge/gstreamer-1.0")
                     ,(string-append #$gst-plugins-base "/lib/gstreamer-1.0")
                     ,(string-append #$gst-plugins-good "/lib/gstreamer-1.0")))
                  ;; Tray icon library is loaded dynamically via dlopen.
                  `("LD_LIBRARY_PATH" ":" suffix
                    (,(string-append #$libappindicator "/lib")))))))
          (delete 'strip))))
    (native-inputs (list dpkg patchelf))
    (inputs
     (list at-spi2-core
           bash-minimal
           cairo
           dbus
           fontconfig
           freetype
           (list gcc "lib")
           gdk-pixbuf
           glib
           (list glib "bin")
           glib-networking
           glibc
           gsettings-desktop-schemas
           gst-plugins-base
           gst-plugins-good
           gstreamer
           gtk+
           harfbuzz
           hicolor-icon-theme
           libappindicator
           libdrm
           libsoup
           libx11
           libxcb
           libxkbcommon
           mesa
           pango
           wayland
           webkitgtk-for-gtk3
           zlib))
    (supported-systems '("x86_64-linux"))
    (home-page "https://github.com/clash-verge-rev/clash-verge-rev")
    (synopsis "Desktop client for Mihomo")
    (description
     "Clash Verge Rev is a Tauri-based desktop client for managing Mihomo
proxy profiles and rules.")
    (license license:gpl3)))
