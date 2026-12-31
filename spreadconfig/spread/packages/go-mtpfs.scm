;;; Personal Guix package: go-mtpfs and its hanwen/usb CGo binding.

(define-module (spread packages go-mtpfs)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages golang-build)
  #:use-module (gnu packages golang-xyz)
  #:use-module (gnu packages libusb)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages pkg-config)
  #:use-module (guix build-system go)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module (guix git-download)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (go-github-com-hanwen-usb
            go-mtpfs))

(define-public go-github-com-hanwen-usb
  (let ((commit "69aee4530ac705cec7c5344418d982aaf15cf0b1")
        (revision "0"))
    (package
      (name "go-github-com-hanwen-usb")
      (version (git-version "0.0.0" revision commit))
      (source
       (origin
         (method url-fetch)
         (uri (string-append
               "https://github.com/hanwen/usb/archive/" commit ".tar.gz"))
         (file-name (string-append name "-" version ".tar.gz"))
         (sha256
          (base32 "1rc2rfgzrhh8j3ysiyabc7p1my904qma27i3h2kndmhzckm1m1qy"))))
      (build-system go-build-system)
      (arguments
       (list
        #:import-path "github.com/hanwen/usb"
        ;; Tests require a physical USB host bus.
        #:tests? #f))
      (native-inputs (list pkg-config))
      (propagated-inputs (list libusb))
      (home-page "https://github.com/hanwen/usb")
      (synopsis "Go CGo bindings for libusb-1.0")
      (description
       "Minimal Go CGo wrapper around @code{libusb-1.0}, used by
@code{go-mtpfs}.")
      (license license:bsd-3))))

(define go-github-com-hanwen-go-fuse-v2-2.11
  (package
    (inherit go-github-com-hanwen-go-fuse-v2)
    (version "2.11.0")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/hanwen/go-fuse/archive/refs/tags/v"
             version ".tar.gz"))
       (file-name (string-append "go-github-com-hanwen-go-fuse-v2-"
                                 version ".tar.gz"))
       (sha256
        (base32 "085bdaypa9sl2rpyfmqbgwd2g7r3y6p53lnma3sw7jqms9rbk9b2"))))))

(define-public go-mtpfs
  (package
    (name "go-mtpfs")
    (version "1.0.1")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/hanwen/go-mtpfs/archive/refs/tags/v"
             version ".tar.gz"))
       (file-name (string-append name "-" version ".tar.gz"))
       (sha256
        (base32 "1xyzzqh7klqpm2z0fg8mqsb6c8wvqz6x238lbnv8dfgivx8fhwgz"))))
    (build-system go-build-system)
    (arguments
     (list
      #:import-path "github.com/hanwen/go-mtpfs"
      #:install-source? #f
      ;; Device tests require an attached MTP device.
      #:tests? #f
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'install 'wrap-fusermount
            (lambda* (#:key inputs outputs #:allow-other-keys)
              ;; Append fuse/bin so setuid /run/privileged/bin/fusermount3 takes
              ;; precedence on Guix System while keeping a fallback for minimal PATHs.
              (wrap-program (string-append (assoc-ref outputs "out")
                                           "/bin/go-mtpfs")
                `("PATH" ":" suffix
                  (,(string-append (assoc-ref inputs "fuse") "/bin")))))))))
    (native-inputs (list pkg-config))
    (inputs
     (list bash-minimal
           fuse
           go-github-com-hanwen-go-fuse-v2-2.11
           go-github-com-hanwen-usb
           go-golang-org-x-sys
           libusb))
    (home-page "https://github.com/hanwen/go-mtpfs")
    (synopsis "FUSE filesystem for mounting Android MTP devices")
    (description
     "@command{go-mtpfs} mounts MTP-capable Android devices as a FUSE
filesystem over USB.")
    (license license:bsd-3)))
