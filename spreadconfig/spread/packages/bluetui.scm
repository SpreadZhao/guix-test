;;; Personal Guix package: bluetui (official static musl x86_64 release).

(define-module (spread packages bluetui)
  #:use-module (guix build-system copy)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (bluetui))

(define-public bluetui
  (package
    (name "bluetui")
    (version "0.8.3")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/pythops/bluetui/releases/download/v"
             version "/bluetui-x86_64-linux-musl"))
       (sha256
        (base32 "1911q277aphw024q9d0ahbzk4mp00nm34mb0rgjrzq5nhqy0gps5"))))
    (build-system copy-build-system)
    (arguments
     (list
      #:install-plan
      #~'(("bluetui-x86_64-linux-musl" "bin/bluetui"))
      #:phases
      #~(modify-phases %standard-phases
          (replace 'unpack
            (lambda* (#:key source #:allow-other-keys)
              (copy-file source "bluetui-x86_64-linux-musl")
              (chmod "bluetui-x86_64-linux-musl" #o555)))
          ;; Prebuilt static musl binary is already stripped.
          (delete 'strip)
          (delete 'validate-runpath))))
    (supported-systems '("x86_64-linux"))
    (home-page "https://github.com/pythops/bluetui")
    (synopsis "TUI for managing Bluetooth devices via BlueZ")
    (description
     "Bluetui is a terminal user interface for managing Bluetooth adapters and
devices on Linux using BlueZ.")
    (license license:gpl3)))
