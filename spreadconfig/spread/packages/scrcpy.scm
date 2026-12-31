;;; Personal Guix package: scrcpy client (built from source with Meson) paired
;;; with the official prebuilt scrcpy-server Android JAR.

(define-module (spread packages scrcpy)
  #:use-module (gnu packages android)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages libusb)
  #:use-module (gnu packages pkg-config)
  #:use-module (gnu packages sdl)
  #:use-module (gnu packages video)
  #:use-module (gnu packages xdisorg)
  #:use-module (guix build-system meson)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (scrcpy))

(define %scrcpy-version "5.2")

(define %scrcpy-server
  (origin
    (method url-fetch)
    (uri (string-append
          "https://github.com/Genymobile/scrcpy/releases/download/v"
          %scrcpy-version "/scrcpy-server-v" %scrcpy-version))
    (sha256
     (base32 "0mkymqdcg1fyjvhp58gvk6lh2ljqc6jld7cyfpxaswjvcz5pgh14"))))

(define-public scrcpy
  (package
    (name "scrcpy")
    (version %scrcpy-version)
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/Genymobile/scrcpy/archive/refs/tags/v"
             version ".tar.gz"))
       (file-name (string-append name "-" version ".tar.gz"))
       (sha256
        (base32 "0d7zya37k4qdjiwyb3ijwzi7b3hss25fc9zjz0n29v1f1gbza869"))))
    (build-system meson-build-system)
    (arguments
     (list
      #:configure-flags
      #~(list (string-append "-Dprebuilt_server=" #$%scrcpy-server))
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'install 'wrap-adb
            (lambda* (#:key inputs outputs #:allow-other-keys)
              (wrap-program (string-append (assoc-ref outputs "out")
                                           "/bin/scrcpy")
                `("PATH" ":" prefix
                  (,(string-append (assoc-ref inputs "adb") "/bin")))))))))
    (native-inputs (list pkg-config))
    (inputs
     (list adb
           bash-minimal
           ffmpeg
           libdrm
           libusb
           libva
           sdl3))
    (home-page "https://github.com/Genymobile/scrcpy")
    (synopsis "Display and control Android devices over USB or TCP/IP")
    (description
     "@command{scrcpy} mirrors and controls Android devices connected via USB
or TCP/IP using @command{adb}, SDL3, and FFmpeg.")
    (license license:asl2.0)))
