;;; Personal Guix packages: libglibutil, libgbinder, python-gbinder, and
;;; Waydroid (Android container runtime for Wayland).

(define-module (spread packages waydroid)
  #:use-module (gnu packages base)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages dns)
  #:use-module (gnu packages gawk)
  #:use-module (gnu packages glib)
  #:use-module (gnu packages gtk)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages pkg-config)
  #:use-module (gnu packages python)
  #:use-module (gnu packages python-build)
  #:use-module (gnu packages python-xyz)
  #:use-module (gnu packages virtualization)
  #:use-module (gnu packages xdisorg)
  #:use-module (guix build-system gnu)
  #:use-module (guix build-system pyproject)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:use-module (guix utils)
  #:export (libglibutil
            libgbinder
            python-gbinder
            waydroid))

(define-public libglibutil
  (package
    (name "libglibutil")
    (version "1.0.83")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/sailfishos/libglibutil/archive/refs/tags/"
             version ".tar.gz"))
       (file-name (string-append name "-" version ".tar.gz"))
       (sha256
        (base32 "08x75wnhswyh8z34qi3kniwh2kiyk7i906r61p9sqpkv3jjgvy69"))))
    (build-system gnu-build-system)
    (arguments
     (list
      #:tests? #f
      #:make-flags
      #~(list "CC=gcc"
              (string-append "LIBDIR=" #$output "/lib")
              (string-append "INSTALL_INCLUDE_DIR=" #$output "/include/gutil")
              (string-append "INSTALL_PKGCONFIG_DIR=" #$output "/lib/pkgconfig"))
      #:phases
      #~(modify-phases %standard-phases
          (delete 'configure)
          (replace 'install
            (lambda* (#:key make-flags #:allow-other-keys)
              (apply invoke "make" "install" "install-dev" make-flags)))
          (add-after 'install 'fix-pkgconfig
            (lambda* (#:key outputs #:allow-other-keys)
              (let ((out (assoc-ref outputs "out")))
                (substitute* (string-append out "/lib/pkgconfig/libglibutil.pc")
                  (("includedir=/usr") (string-append "includedir=" out)))))))))
    (native-inputs (list pkg-config))
    (propagated-inputs (list glib))
    (home-page "https://github.com/sailfishos/libglibutil")
    (synopsis "Library of GLib utilities")
    (description
     "@code{libglibutil} provides small GLib utility functions used by
@code{libgbinder} and Waydroid.")
    (license license:bsd-3)))

(define-public libgbinder
  (package
    (name "libgbinder")
    (version "1.1.45")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/mer-hybris/libgbinder/archive/refs/tags/"
             version ".tar.gz"))
       (file-name (string-append name "-" version ".tar.gz"))
       (sha256
        (base32 "1889xz0ddcjmkg66ifv3qmni1hwh374aqma65xjbw3rq7j2yhh1p"))))
    (build-system gnu-build-system)
    (arguments
     (list
      #:tests? #f
      #:make-flags
      #~(list "CC=gcc"
              (string-append "LIBDIR=" #$output "/lib")
              (string-append "INSTALL_INCLUDE_DIR=" #$output "/include/gbinder")
              (string-append "INSTALL_PKGCONFIG_DIR=" #$output "/lib/pkgconfig"))
      #:phases
      #~(modify-phases %standard-phases
          (delete 'configure)
          (replace 'install
            (lambda* (#:key make-flags #:allow-other-keys)
              (apply invoke "make" "install" "install-dev" make-flags)))
          (add-after 'install 'fix-pkgconfig
            (lambda* (#:key outputs #:allow-other-keys)
              (let ((out (assoc-ref outputs "out")))
                (substitute* (string-append out "/lib/pkgconfig/libgbinder.pc")
                  (("includedir=/usr") (string-append "includedir=" out)))))))))
    (native-inputs (list pkg-config))
    (propagated-inputs (list glib libglibutil))
    (home-page "https://github.com/mer-hybris/libgbinder")
    (synopsis "GLib-style interface to Linux binder IPC")
    (description
     "@code{libgbinder} provides a GLib-style C API for communicating with
Android binder services.")
    (license license:bsd-3)))

(define-public python-gbinder
  (package
    (name "python-gbinder")
    (version "1.3.1")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/waydroid/gbinder-python/archive/refs/tags/"
             version ".tar.gz"))
       (file-name (string-append name "-" version ".tar.gz"))
       (sha256
        (base32 "0lwkmb1jp5rki40j6969s4y3njsk7m78h2rdan59chdpc6npz0r7"))))
    (build-system pyproject-build-system)
    (arguments (list #:tests? #f))
    (native-inputs (list pkg-config python-cython python-setuptools))
    (inputs (list libgbinder))
    (home-page "https://github.com/waydroid/gbinder-python")
    (synopsis "Python bindings for libgbinder")
    (description
     "Cython bindings to @code{libgbinder} used by Waydroid.")
    (license license:gpl3+)))

(define-public waydroid
  (package
    (name "waydroid")
    (version "1.6.3")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/waydroid/waydroid/archive/refs/tags/"
             version ".tar.gz"))
       (file-name (string-append name "-" version ".tar.gz"))
       (sha256
        (base32 "19fqfrawihm9i9f6c5c35jy3h0a98qa9fq3hgyzff2wbxf3s4f7i"))))
    (build-system gnu-build-system)
    (arguments
     (list
      #:tests? #f
      #:make-flags
      #~(list (string-append "PREFIX=" #$output)
              (string-append "SYSCONFDIR=" #$output "/etc")
              "USE_SYSTEMD=0"
              "USE_NFTABLES=1")
      #:phases
      #~(modify-phases %standard-phases
          (delete 'configure)
          (delete 'build)
          (add-after 'install 'patch-and-wrap
            (lambda* (#:key inputs outputs #:allow-other-keys)
              (let* ((out (assoc-ref outputs "out"))
                     (sh (search-input-file inputs "/bin/sh"))
                     (waydroid-py (string-append out "/lib/waydroid/waydroid.py"))
                     (net-sh (string-append out "/lib/waydroid/data/scripts/waydroid-net.sh"))
                     (site-dir (string-append "/lib/python"
                                              #$(version-major+minor
                                                 (package-version python))
                                              "/site-packages"))
                     (pythonpath
                      (string-join
                       (map (lambda (pkg) (string-append pkg site-dir))
                            (list #$python-dbus
                                  #$python-gbinder
                                  #$python-pyclip
                                  #$python-pygobject))
                       ":"))
                     (typelib (getenv "GI_TYPELIB_PATH")))
                (substitute* (list (string-append out "/lib/waydroid/tools/helpers/run.py")
                                   (string-append out "/lib/waydroid/tools/helpers/lxc.py"))
                  (("\"sh\"") (string-append "\"" sh "\"")))
                ;; Keep waydroid-net.sh self-contained even under D-Bus activation.
                (wrap-program net-sh
                  `("PATH" ":" prefix
                    (,(string-append #$(file-append coreutils "/bin"))
                     ,(string-append #$(file-append dnsmasq "/sbin"))
                     ,(string-append #$(file-append gawk "/bin"))
                     ,(string-append #$(file-append glibc "/bin"))
                     ,(string-append #$(file-append iproute "/sbin"))
                     ,(string-append #$(file-append lxc "/bin"))
                     ,(string-append #$(file-append nftables "/sbin")))))
                ;; Patch D-Bus activation Exec path to store bin/waydroid.
                (let ((dbus-svc (string-append out "/share/dbus-1/system-services/id.waydro.Container.service")))
                  (when (file-exists? dbus-svc)
                    (substitute* dbus-svc
                      (("Exec=/usr/bin/waydroid")
                       (string-append "Exec=" out "/bin/waydroid")))))
                ;; Wrap waydroid.py with explicit runtime Python modules, GI typelibs,
                ;; and core runtime tools without exposing python3 on user PATH.
                (wrap-program waydroid-py
                  `("GUIX_PYTHONPATH" ":" prefix (,pythonpath))
                  `("GI_TYPELIB_PATH" ":" prefix (,typelib))
                  `("PATH" ":" prefix
                    (,(string-append #$(file-append coreutils "/bin"))
                     ,(string-append #$(file-append gawk "/bin"))
                     ,(string-append #$(file-append kmod "/bin"))
                     ,(string-append #$(file-append lxc "/bin"))
                     ,(string-append #$(file-append util-linux "/bin"))
                     ,(string-append #$(file-append wl-clipboard "/bin")))))))))))
    (inputs
     (list bash-minimal
           coreutils
           dnsmasq
           gawk
           glib
           glibc
           gobject-introspection
           gtk+
           iproute
           kmod
           lxc
           nftables
           python
           python-dbus
           python-gbinder
           python-pyclip
           python-pygobject
           util-linux
           wl-clipboard))
    (home-page "https://waydro.id")
    (synopsis "Container-based Android system for Wayland desktops")
    (description
     "Waydroid runs a full Android system in an LXC container integrated with
a Linux Wayland desktop.")
    (license license:gpl3)))
