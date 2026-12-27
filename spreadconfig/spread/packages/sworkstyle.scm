;;; Personal Guix package: sworkstyle (Lyr-7D1h/swayest_workstyle).
;;; Dynamically renames Sway workspaces with application Nerd Font icons.

(define-module (spread packages sworkstyle)
  #:use-module (guix build-system cargo)
  #:use-module (guix git-download)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (sworkstyle))

(define-public sworkstyle
  (package
    (name "sworkstyle")
    (version "1.4.0")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
              (url "https://github.com/Lyr-7D1h/swayest_workstyle")
              (commit version)))
       (file-name (git-file-name name version))
       (sha256
        (base32 "08zp3r0z461qfz3k340c2axnqrd1vs1g9zd2g3fp6r537ldw8nsp"))))
    (build-system cargo-build-system)
    (arguments
     (list #:install-source? #f))
    (inputs (cargo-inputs 'sworkstyle #:module '(spread packages rust-crates)))
    (home-page "https://github.com/Lyr-7D1h/swayest_workstyle")
    (synopsis "Map Sway workspace names to application icons")
    (description
     "@command{sworkstyle} monitors Sway IPC events and updates workspace names
with icons matching the running windows.")
    (license license:expat)))
