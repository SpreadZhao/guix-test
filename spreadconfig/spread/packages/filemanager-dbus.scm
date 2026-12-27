;;; Personal Guix package: org.freedesktop.FileManager1.common.
;;; Bridges D-Bus org.freedesktop.FileManager1 calls to a configured launcher.

(define-module (spread packages filemanager-dbus)
  #:use-module (gnu packages freedesktop)
  #:use-module (gnu packages glib)
  #:use-module (gnu packages pkg-config)
  #:use-module (guix build-system meson)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module (guix git-download)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (org-freedesktop-filemanager1-common))

(define-public org-freedesktop-filemanager1-common
  (let ((commit "7f516129ac71be409dc415421859de68c1a2ed0e")
        (revision "0"))
    (package
      (name "org-freedesktop-filemanager1-common")
      (version (git-version "0.1" revision commit))
      (source
       (origin
         (method url-fetch)
         (uri (string-append
               "https://github.com/boydaihungst/"
               "org.freedesktop.FileManager1.common/archive/"
               commit ".tar.gz"))
         (file-name (string-append name "-" version ".tar.gz"))
         (sha256
          (base32 "04503gywnpw0ycnh14dljfnj020qhla358ykfwhryx344npfc8i1"))))
      (build-system meson-build-system)
      (arguments
       (list
        #:configure-flags
        #~(list "-Dsd-bus-provider=libelogind"
                "-Dsystemd=disabled")
        #:phases
        #~(modify-phases %standard-phases
            ;; Upstream meson.build only installs the D-Bus activation file
            ;; when systemd is enabled; install it directly for D-Bus activation.
            (add-after 'install 'install-dbus-service
              (lambda* (#:key outputs #:allow-other-keys)
                (let* ((out (assoc-ref outputs "out"))
                       (dir (string-append out "/share/dbus-1/services")))
                  (mkdir-p dir)
                  (call-with-output-file
                      (string-append dir "/org.freedesktop.FileManager1.service")
                    (lambda (port)
                      (format port
                              "[D-BUS Service]\nName=org.freedesktop.FileManager1\nExec=~a/libexec/file_manager_dbus\n"
                              out)))))))))
      (native-inputs (list pkg-config))
      (inputs (list dbus elogind))
      (home-page "https://github.com/boydaihungst/org.freedesktop.FileManager1.common")
      (synopsis "D-Bus FileManager1 bridge for custom file managers")
      (description
       "Implements the @code{org.freedesktop.FileManager1} D-Bus interface using
@code{libelogind} and dispatches @code{ShowFolders}, @code{ShowItems}, and
@code{ShowItemProperties} requests to a user-configured wrapper script.")
      (license license:expat))))
