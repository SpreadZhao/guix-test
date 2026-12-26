;;; Personal Guix package: antigravity-cli (official Linux x86_64 release binary).
;;; Installed in the independent agents Guix profile rather than Home.

(define-module (spread packages antigravity-cli)
  #:use-module (gnu packages base)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (nonguix build-system binary)
  #:use-module ((nonguix licenses) #:prefix license:)
  #:export (antigravity-cli))

(define-public antigravity-cli
  (package
    (name "antigravity-cli")
    (version "1.6.5")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://storage.googleapis.com/antigravity-public/antigravity-cli/"
             version "-6315821237141504/linux-x64/cli_linux_x64.tar.gz"))
       (sha256
        (base32 "01lz555ywwdmmr2sr6kxzj7jg02yjxx238b0p2kmy4989lgdxx8a"))))
    (build-system binary-build-system)
    (arguments
     (list
      #:patchelf-plan
      #~'(("antigravity" ("glibc")))
      #:install-plan
      #~'(("antigravity" "bin/agy"))
      #:phases
      #~(modify-phases %standard-phases
          (replace 'unpack
            (lambda* (#:key source #:allow-other-keys)
              (invoke "tar" "-xzf" source)))
          ;; Upstream binary is already stripped.
          (delete 'strip))))
    (inputs (list glibc))
    (supported-systems '("x86_64-linux"))
    (home-page "https://antigravity.google")
    (synopsis "Google Antigravity terminal agent CLI (upstream binary release)")
    (description
     "This package provides Google's Antigravity terminal agent CLI (installed
as @command{agy}) from the official Linux x86_64 release archive.")
    (license (license:nonfree "https://antigravity.google/terms"))))
