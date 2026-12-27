;;; Personal Guix package: shmooz (Wayland zoom, annotation, and color picker).

(define-module (spread packages shmooz)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages freedesktop)
  #:use-module (gnu packages pkg-config)
  #:use-module (gnu packages xdisorg)
  #:use-module (guix build-system cargo)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (shmooz))

(define-public shmooz
  (package
    (name "shmooz")
    (version "0.3.0")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/chmouel/shmooz/archive/refs/tags/v"
             version ".tar.gz"))
       (file-name (string-append name "-" version ".tar.gz"))
       (sha256
        (base32 "0f4ws8d61j75jvdbrwc23n60hf8mlqim1zq74a5zjvsbf747djk4"))))
    (build-system cargo-build-system)
    (arguments
     (list
      #:install-source? #f
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'install 'wrap-wl-clipboard
            (lambda* (#:key inputs outputs #:allow-other-keys)
              (wrap-program (string-append (assoc-ref outputs "out")
                                           "/bin/shmooz")
                `("PATH" ":" prefix
                  (,(dirname (search-input-file inputs "/bin/wl-copy"))))))))))
    (native-inputs (list pkg-config))
    (inputs
     (cons* bash-minimal
            libxkbcommon
            wayland
            wl-clipboard
            (cargo-inputs 'shmooz #:module '(spread packages rust-crates))))
    (home-page "https://github.com/chmouel/shmooz")
    (synopsis "Zoom, annotate, capture screenshots, and pick colors on Wayland")
    (description
     "@command{shmooz} is a Wayland screen magnifier with on-screen annotation,
screenshot capture, and color-picking support.")
    (license license:asl2.0)))
