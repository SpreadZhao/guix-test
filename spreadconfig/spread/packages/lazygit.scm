;;; Personal Guix package: lazygit (official static Linux x86_64 release).

(define-module (spread packages lazygit)
  #:use-module (guix build-system copy)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (lazygit))

(define-public lazygit
  (package
    (name "lazygit")
    (version "0.68.0")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/jesseduffield/lazygit/releases/download/v"
             version "/lazygit_" version "_linux_x86_64.tar.gz"))
       (sha256
        (base32 "192qgk6naa0axffhjf0afibjx11qkl036zwxsqfabxckw6qv5n56"))))
    (build-system copy-build-system)
    (arguments
     (list
      #:install-plan
      #~'(("lazygit" "bin/")
          ("LICENSE" "share/doc/lazygit/")
          ("README.md" "share/doc/lazygit/"))
      #:phases
      #~(modify-phases %standard-phases
          ;; Prebuilt Go binary is already statically linked and stripped.
          (delete 'strip)
          (delete 'validate-runpath))))
    (supported-systems '("x86_64-linux"))
    (home-page "https://github.com/jesseduffield/lazygit")
    (synopsis "Simple terminal UI for git commands")
    (description
     "Lazygit is an interactive terminal user interface for Git commands,
packaged here from the official static Linux x86_64 release binary.")
    (license license:expat)))
