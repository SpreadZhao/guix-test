;;; Personal Guix package: pass-secret-portal.
;;; Minimal xdg-desktop-portal Secret backend linked against Guix's libelogind.

(define-module (spread packages pass-secret-portal)
  #:use-module (gnu packages freedesktop)
  #:use-module (gnu packages pkg-config)
  #:use-module (guix build-system gnu)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module (guix git-download)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (pass-secret-portal))

(define-public pass-secret-portal
  (let ((commit "716665b338114b66e2f9ff7d28eaf8dbef384f47")
        (revision "0"))
    (package
      (name "pass-secret-portal")
      (version (git-version "0.1.0" revision commit))
      (source
       (origin
         (method url-fetch)
         (uri (string-append
               "https://github.com/SpreadZhao/pass-secret-portal/archive/"
               commit ".tar.gz"))
         (file-name (string-append name "-" version ".tar.gz"))
         (sha256
          (base32 "157qlh22f9vs9b4k265d0w5s41riy57agzwpc3r51099hh76dwrn"))))
      (build-system gnu-build-system)
      (arguments
       (list
        #:tests? #f
        #:phases
        #~(modify-phases %standard-phases
            (delete 'configure)
            (add-before 'build 'use-libelogind
              (lambda _
                (substitute* "src/pass-secret-portal.c"
                  (("<systemd/sd-") "<elogind/sd-"))))
            (replace 'build
              (lambda _
                (invoke "sh" "-c"
                        (string-append
                         "gcc -std=c11 -O2 -Wall -Wextra -Werror -pedantic "
                         "$(pkg-config --cflags libelogind) "
                         "-o pass-secret-portal src/pass-secret-portal.c "
                         "$(pkg-config --libs libelogind)"))))
            (replace 'install
              (lambda* (#:key outputs #:allow-other-keys)
                (let* ((out (assoc-ref outputs "out"))
                       (dbus-dir (string-append out "/share/dbus-1/services")))
                  (install-file "pass-secret-portal" (string-append out "/bin"))
                  (install-file "data/pass-secret-portal.portal"
                                (string-append out
                                               "/share/xdg-desktop-portal/portals"))
                  (mkdir-p dbus-dir)
                  (call-with-output-file
                      (string-append
                       dbus-dir
                       "/org.freedesktop.impl.portal.desktop.passsecret.service")
                    (lambda (port)
                      (format port
                              "[D-BUS Service]\nName=org.freedesktop.impl.portal.desktop.passsecret\nExec=~a/bin/pass-secret-portal\n"
                              out)))))))))
      (native-inputs (list pkg-config))
      (inputs (list elogind))
      (home-page "https://github.com/SpreadZhao/pass-secret-portal")
      (synopsis "Minimal Secret portal backed by org.freedesktop.secrets")
      (description
       "@command{pass-secret-portal} implements
@code{org.freedesktop.impl.portal.Secret} against an existing Secret Service
provider using @code{libelogind}.")
      (license license:expat))))
