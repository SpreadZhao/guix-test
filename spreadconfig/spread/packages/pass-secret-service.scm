;;; Personal Guix package: pass-secret-service and its two missing Python
;;; dependencies (python-dbus-next and python-pypass).

(define-module (spread packages pass-secret-service)
  #:use-module (gnu packages gnupg)
  #:use-module (gnu packages python-build)
  #:use-module (gnu packages python-crypto)
  #:use-module (gnu packages python-xyz)
  #:use-module (gnu packages version-control)
  #:use-module (guix build-system pyproject)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module (guix git-download)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (pass-secret-service))

(define python-dbus-next
  (package
    (name "python-dbus-next")
    (version "0.2.3")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/altdesktop/python-dbus-next/archive/refs/tags/v"
             version ".tar.gz"))
       (file-name (string-append name "-" version ".tar.gz"))
       (sha256
        (base32 "0nggps85gq1f2lp9gf8kv1am3zihdk65zdg8hy2xs3p51ndnh6fv"))))
    (build-system pyproject-build-system)
    (arguments (list #:tests? #f))
    (native-inputs (list python-setuptools python-wheel))
    (home-page "https://github.com/altdesktop/python-dbus-next")
    (synopsis "Zero-dependency D-Bus library for Python with asyncio support")
    (description
     "@code{dbus-next} is a Python library for D-Bus supporting asyncio and
GLib main loops.")
    (license license:expat)))

(define python-pypass
  (package
    (name "python-pypass")
    (version "0.2.1")
    (source
     (origin
       (method url-fetch)
       (uri (pypi-uri "pypass" version))
       (sha256
        (base32 "1nm4mj7pd7gz4ghic6b3wrnd1b59hd1f0axavdabfl79wy511l7r"))))
    (build-system pyproject-build-system)
    (arguments
     (list
      #:tests? #f
      #:phases
      #~(modify-phases %standard-phases
          ;; enum34 is a legacy Python 2 backport; Python 3 ships stdlib enum.
          (add-before 'build 'patch-pypass
            (lambda* (#:key inputs #:allow-other-keys)
              (substitute* "requirements.txt"
                (("^enum34.*$") ""))
              ;; Upstream probes `which gpg2' / `which gpg' at import time;
              ;; bind directly to Guix's gnupg store path instead.
              (let ((gpg (search-input-file inputs "/bin/gpg")))
                (substitute* "pypass/passwordstore.py"
                  (("^if subprocess\\.call\\(")
                   (string-append "GPG_BIN = " (object->string gpg)
                                  "\nif False and subprocess.call("))
                  (("^elif subprocess\\.call\\(")
                   "elif False and subprocess.call(")
                  (("^else:")
                   "elif False:"))))))))
    (native-inputs (list python-pbr python-setuptools python-wheel))
    (inputs (list gnupg))
    (propagated-inputs
     (list python-click python-colorama python-pexpect))
    (home-page "https://github.com/aviau/python-pass")
    (synopsis "Python library for accessing password-store repositories")
    (description
     "@code{pypass} reads and writes GPG-encrypted entries compatible with the
standard Unix password manager @command{pass}.")
    (license license:gpl3+)))

(define-public pass-secret-service
  (let ((commit "4ba0f4b6c0667192263c385c13b5ec42a87af9ff")
        (revision "0"))
    (package
      (name "pass-secret-service")
      (version (git-version "0.1" revision commit))
      (source
       (origin
         (method url-fetch)
         (uri (string-append
               "https://github.com/mdellweg/pass_secret_service/archive/"
               commit ".tar.gz"))
         (file-name (string-append name "-" version ".tar.gz"))
         (sha256
          (base32 "19lhif7827pfl4ghlsp93zxdqv2sbnwc0vxb1jbxcah0cqfia8ay"))))
      (build-system pyproject-build-system)
      (arguments
       (list
        #:tests? #f
        #:phases
        #~(modify-phases %standard-phases
            (add-after 'wrap 'wrap-runtime-tools
              (lambda* (#:key inputs outputs #:allow-other-keys)
                (wrap-program (string-append (assoc-ref outputs "out")
                                             "/bin/pass_secret_service")
                  `("PATH" ":" prefix
                    (,(dirname (search-input-file inputs "/bin/gpg"))
                     ,(dirname (search-input-file inputs "/bin/git"))))))))))
      (native-inputs (list python-setuptools python-wheel))
      (inputs
       (list gnupg
             git-minimal
             python-click
             python-cryptography
             python-dbus-next
             python-decorator
             python-pypass))
      (home-page "https://github.com/mdellweg/pass_secret_service")
      (synopsis "FreeDesktop.org Secret Service implementation backed by pass")
      (description
       "@command{pass_secret_service} exposes a @command{pass} password store
over the @code{org.freedesktop.secrets} D-Bus interface.")
      (license license:gpl3))))
