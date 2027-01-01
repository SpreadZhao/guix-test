;;; Personal Guix package: LACT (Linux GPU Configuration Tool), packaged from
;;; the official Debian 13 amd64 .deb release against Guix GTK4/libadwaita.

(define-module (spread packages lact)
  #:use-module (gnu packages base)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages debian)
  #:use-module (gnu packages elf)
  #:use-module (gnu packages freedesktop)
  #:use-module (gnu packages gcc)
  #:use-module (gnu packages gl)
  #:use-module (gnu packages glib)
  #:use-module (gnu packages gnome)
  #:use-module (gnu packages gtk)
  #:use-module (gnu packages vulkan)
  #:use-module (gnu packages window-management)
  #:use-module (gnu packages xdisorg)
  #:use-module (guix build-system copy)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (lact))

(define-public lact
  (package
    (name "lact")
    (version "0.10.2")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/ilya-zlobintsev/LACT/releases/download/v"
             version "/lact-" version "-0.amd64.debian-13.deb"))
       (sha256
        (base32 "1865wb8v006n3xxgb6m9z248ikgs4y29rs9r3z61k495s3qgv7l9"))))
    (build-system copy-build-system)
    (arguments
     (list
      #:install-plan
      #~'(("release/usr/bin/lact" "bin/lact")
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
                     (bin (string-append out "/bin/lact"))
                     (patchelf (search-input-file inputs "/bin/patchelf"))
                     (loader (search-input-file inputs "/lib/ld-linux-x86-64.so.2"))
                     (runtime-lib-dirs
                      (list #$(file-append cairo "/lib")
                            (string-append #$gcc:lib "/lib")
                            #$(file-append gdk-pixbuf "/lib")
                            #$(file-append glib "/lib")
                            #$(file-append glibc "/lib")
                            #$(file-append graphene "/lib")
                            #$(file-append gtk "/lib")
                            #$(file-append libadwaita "/lib")
                            #$(file-append libdisplay-info "/lib")
                            #$(file-append libdrm "/lib")
                            #$(file-append libglvnd "/lib")
                            #$(file-append (this-package-input "mesa") "/lib")
                            #$(file-append pango "/lib")
                            #$(file-append vulkan-loader "/lib")
                            #$(file-append wayland "/lib")))
                     (rpath (string-join runtime-lib-dirs ":")))
                (chmod bin #o755)
                (invoke patchelf "--set-interpreter" loader bin)
                (invoke patchelf "--set-rpath" rpath bin)
                (chmod bin #o555)
                (substitute* (string-append out "/share/applications/io.github.ilya_zlobintsev.LACT.desktop")
                  (("^Exec=lact gui") (string-append "Exec=" bin " gui")))
                (wrap-program bin
                  `("XDG_DATA_DIRS" ":" prefix
                    (,(string-append #$gtk "/share")
                     ,(string-append #$libadwaita "/share")
                     ,(string-append #$gsettings-desktop-schemas "/share")
                     ,(string-append #$hicolor-icon-theme "/share")))
                  `("LD_LIBRARY_PATH" ":" suffix
                    (,(string-append #$libdrm "/lib")
                     ,(string-append #$vulkan-loader "/lib")))))))
          (delete 'strip))))
    (native-inputs (list dpkg patchelf))
    (inputs
     (list bash-minimal
           cairo
           (list gcc "lib")
           gdk-pixbuf
           glib
           glibc
           graphene
           gsettings-desktop-schemas
           gtk
           hicolor-icon-theme
           libadwaita
           libdisplay-info
           libdrm
           libglvnd
           mesa
           pango
           vulkan-loader
           wayland))
    (supported-systems '("x86_64-linux"))
    (home-page "https://github.com/ilya-zlobintsev/LACT")
    (synopsis "Linux GPU control daemon and GTK4 GUI")
    (description
     "LACT provides a privileged daemon and GTK4 interface for monitoring and
controlling AMD, Intel, and NVIDIA GPUs on Linux.")
    (license license:expat)))
