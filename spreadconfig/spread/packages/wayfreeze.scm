;;; Personal Guix package: wayfreeze (Wayland screen freeze utility).

(define-module (spread packages wayfreeze)
  #:use-module (gnu packages freedesktop)
  #:use-module (gnu packages pkg-config)
  #:use-module (gnu packages xdisorg)
  #:use-module (guix build-system cargo)
  #:use-module (guix download)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (wayfreeze))

(define-public wayfreeze
  (package
    (name "wayfreeze")
    (version "0.2.1")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/Jappie3/wayfreeze/archive/refs/tags/"
             version ".tar.gz"))
       (file-name (string-append name "-" version ".tar.gz"))
       (sha256
        (base32 "0ccmkanswscd9c83vxbwh77d2xa4if5gs1i1vvfrzwsmavmv0ysf"))))
    (build-system cargo-build-system)
    (arguments
     (list #:install-source? #f))
    (native-inputs (list pkg-config))
    (inputs
     (cons* libxkbcommon
            wayland
            (cargo-inputs 'wayfreeze #:module '(spread packages rust-crates))))
    (home-page "https://github.com/Jappie3/wayfreeze")
    (synopsis "Freeze the Wayland screen during region selection")
    (description
     "@command{wayfreeze} captures the current Wayland outputs and displays a
frozen fullscreen overlay until dismissed, allowing tools such as
@command{slurp} and @command{grim} to select a region without motion.")
    (license license:agpl3)))
