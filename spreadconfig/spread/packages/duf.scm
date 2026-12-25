;;; Personal Guix package: duf (official static Linux x86_64 release).

(define-module (spread packages duf)
  #:use-module (guix build-system copy)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (duf))

(define-public duf
  (package
    (name "duf")
    (version "0.9.1")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/muesli/duf/releases/download/v"
             version "/duf_" version "_linux_x86_64.tar.gz"))
       (sha256
        (base32 "1rrdhd9z2l8xyfpr15180qnzl52dbrq69dmb75lybib2f0g8bpas"))))
    (build-system copy-build-system)
    (arguments
     (list
      #:install-plan
      #~'(("duf" "bin/")
          ("duf.1" "share/man/man1/"))
      #:phases
      #~(modify-phases %standard-phases
          ;; Prebuilt Go binary is already statically linked and stripped.
          (delete 'strip)
          (delete 'validate-runpath))))
    (supported-systems '("x86_64-linux"))
    (home-page "https://github.com/muesli/duf")
    (synopsis "Disk usage and free utility")
    (description
     "Duf is a terminal disk usage/free utility with colored, grouped output,
packaged here from the official static Linux x86_64 release binary.")
    (license license:expat)))
