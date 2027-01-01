;;; Personal Guix package: input-remapper (evdev/uinput button remapping daemon
;;; and GTK3 UI), with Python and GI runtime kept strictly in inputs so python3
;;; stays off user PATH.

(define-module (spread packages input-remapper)
  #:use-module (gnu packages base)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages glib)
  #:use-module (gnu packages gnome)
  #:use-module (gnu packages gtk)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages python)
  #:use-module (gnu packages python-build)
  #:use-module (gnu packages python-xyz)
  #:use-module (guix build-system pyproject)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (input-remapper))

(define-public input-remapper
  (package
    (name "input-remapper")
    (version "2.2.1")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/sezanzeb/input-remapper/archive/refs/tags/"
             version ".tar.gz"))
       (file-name (string-append name "-" version ".tar.gz"))
       (sha256
        (base32 "0brdwqsbvb54nbjz6h3jahl98safm48bjx68rd1jk7z2564dblva"))))
    (build-system pyproject-build-system)
    (arguments
     (list
      #:tests? #f
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'unpack 'patch-paths
            (lambda* (#:key inputs outputs #:allow-other-keys)
              (let ((out (assoc-ref outputs "out"))
                    (pgrep (search-input-file inputs "/bin/pgrep"))
                    (who (search-input-file inputs "/bin/who")))
                (substitute* "inputremapper/installation_info.py"
                  (("DATA_DIR = \"/usr/share/input-remapper\"")
                   (string-append "DATA_DIR = \"" out "/share/input-remapper\"")))
                ;; Guix wrap-program executes .input-remapper-service-real as
                ;; argv[0], so recognize both names in is_service().
                (substitute* "inputremapper/utils.py"
                  (("sys\\.argv\\[0\\]\\.endswith\\(\"input-remapper-service\"\\)")
                   "sys.argv[0].endswith((\"input-remapper-service\", \".input-remapper-service-real\"))"))
                ;; pkexec resets PATH; invoke store paths directly and match
                ;; org.freedesktop.policykit.exec.path verbatim.
                (substitute* "inputremapper/bin/input_remapper_control.py"
                  (("f\"input-remapper-reader-service\\{debug_flag\\}\"")
                   (string-append "f\"" out "/bin/input-remapper-reader-service{debug_flag}\""))
                  (("f\"input-remapper-service --hide-info\\{debug_flag\\}\"")
                   (string-append "f\"" out "/bin/input-remapper-service --hide-info{debug_flag}\""))
                  (("\\[\"who\"\\]")
                   (string-append "[\"" who "\"]")))
                (substitute* "inputremapper/gui/reader_service.py"
                  (("\\[\"pgrep\"")
                   (string-append "[\"" pgrep "\""))
                  (("pkexec input-remapper-control")
                   (string-append "pkexec " out "/bin/input-remapper-control")))
                (substitute* "inputremapper/daemon.py"
                  (("pkexec input-remapper-control")
                   (string-append "pkexec " out "/bin/input-remapper-control")))
                (substitute* "data/input-remapper.policy"
                  (("/usr/bin/input-remapper-control")
                   (string-append out "/bin/input-remapper-control")))
                (substitute* "data/99-input-remapper.rules"
                  (("/bin/input-remapper-control")
                   (string-append out "/bin/input-remapper-control")))
                (substitute* "data/input-remapper-gtk.desktop"
                  (("^Exec=input-remapper-gtk")
                   (string-append "Exec=" out "/bin/input-remapper-gtk"))))))
          (add-after 'install 'install-data-and-bin
            (lambda* (#:key outputs #:allow-other-keys)
              (let* ((out (assoc-ref outputs "out"))
                     (bin (string-append out "/bin"))
                     (share (string-append out "/share"))
                     (data-dest (string-append share "/input-remapper"))
                     (udev-dest (string-append out "/lib/udev/rules.d"))
                     (dbus-dest (string-append out "/etc/dbus-1/system.d"))
                     (polkit-dest (string-append share "/polkit-1/actions"))
                     (apps-dest (string-append share "/applications"))
                     (icons-dest (string-append share "/icons/hicolor/scalable/apps"))
                     (meta-dest (string-append share "/metainfo")))
                (for-each (lambda (script)
                            (install-file script bin)
                            (chmod (string-append bin "/" (basename script)) #o555))
                          '("bin/input-remapper-control"
                            "bin/input-remapper-gtk"
                            "bin/input-remapper-reader-service"
                            "bin/input-remapper-service"))
                (copy-recursively "data" data-dest)
                (install-file "data/input-remapper-gtk.desktop" apps-dest)
                (install-file "data/input-remapper.svg" icons-dest)
                (install-file "data/io.github.sezanzeb.input_remapper.metainfo.xml"
                              meta-dest)
                (install-file "data/input-remapper.policy" polkit-dest)
                (install-file "data/inputremapper.Control.conf" dbus-dest)
                (install-file "data/69-input-remapper-forwarded.rules" udev-dest)
                (install-file "data/99-input-remapper.rules" udev-dest))))
          (add-after 'wrap 'wrap-gi-and-data
            (lambda* (#:key outputs #:allow-other-keys)
              (let* ((out (assoc-ref outputs "out"))
                     (typelib (getenv "GI_TYPELIB_PATH")))
                (for-each
                 (lambda (prog)
                   (wrap-program (string-append out "/bin/" prog)
                     `("GI_TYPELIB_PATH" ":" prefix (,typelib))
                     `("XDG_DATA_DIRS" ":" prefix
                       (,(string-append #$gtk+ "/share")
                        ,(string-append #$gsettings-desktop-schemas "/share")
                        ,(string-append #$hicolor-icon-theme "/share")
                        ,(string-append out "/share")))))
                 '("input-remapper-control"
                   "input-remapper-gtk"
                   "input-remapper-reader-service"
                   "input-remapper-service"))))))))
    (native-inputs (list python-setuptools python-wheel))
    ;; Keep Python dependencies in inputs (not propagated-inputs) so python3
    ;; never leaks onto system or user PATH.
    (inputs
     (list at-spi2-core
           bash-minimal
           coreutils
           gdk-pixbuf
           glib
           gobject-introspection
           gsettings-desktop-schemas
           gtk+
           gtksourceview-4
           hicolor-icon-theme
           pango
           procps
           python
           python-dasbus
           python-evdev
           python-packaging
           python-psutil
           python-pycairo
           python-pydantic
           python-pygobject))
    (home-page "https://github.com/sezanzeb/input-remapper")
    (synopsis "Input device button remapping daemon and GTK3 UI")
    (description
     "Input Remapper maps keys, mouse buttons, and tablet pad shortcuts to
arbitrary key combinations via Linux evdev and uinput.")
    (license license:gpl3+)))
