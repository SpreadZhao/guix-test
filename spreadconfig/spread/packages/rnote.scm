;;; Personal Guix package: Rnote built from the official pre-vendored release
;;; tarball with Meson and Cargo.

(define-module (spread packages rnote)
  #:use-module (gnu packages cmake)
  #:use-module (gnu packages freedesktop)
  #:use-module (gnu packages gettext)
  #:use-module (gnu packages glib)
  #:use-module (gnu packages gnome)
  #:use-module (gnu packages gstreamer)
  #:use-module (gnu packages gtk)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages llvm)
  #:use-module (gnu packages pkg-config)
  #:use-module (gnu packages python)
  #:use-module (gnu packages rust)
  #:use-module (gnu packages xml)
  #:use-module (guix build-system meson)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (rnote))

(define-public rnote
  (package
    (name "rnote")
    (version "0.14.2")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/flxzt/rnote/releases/download/v"
             version "/rnote-" version ".tar.xz"))
       (sha256
        (base32 "0472ivakjhyx34w1fkfny5d0x2ikx5cqa93j6gm82hll0wh3zr9b"))))
    (build-system meson-build-system)
    (arguments
     (list
      #:glib-or-gtk? #t
      ;; Cargo parallelizes crate builds internally; run ninja targets serially
      ;; so rnote and rnote-cli share Cargo build artifacts without competing.
      #:parallel-build? #f
      #:configure-flags #~(list "-Dcli=true")
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'unpack 'patch-build-aux
            (lambda _
              ;; Move vendor/ outside the source tree before patch-source-shebangs
              ;; so Cargo .cargo-checksum.json digests remain intact.
              (rename-file "vendor" "../rnote-vendor")
              (chmod "build-aux/cargo_build.py" #o755)
              (chmod "build-aux/meson_post_install.py" #o755)
              ;; Guix profiles regenerate fontconfig caches outside the build sandbox.
              (substitute* "build-aux/meson_post_install.py"
                (("call\\(\\[\"fc-cache\", \"-v\", \"-f\"\\]\\)")
                 "pass"))))
          (add-after 'configure 'setup-offline-cargo
            (lambda* (#:key inputs #:allow-other-keys)
              (let* ((source-dir (canonicalize-path
                                  (string-append "../rnote-" #$version)))
                     (vendor-dir (canonicalize-path "../rnote-vendor"))
                     (cargo-home (string-append (getcwd) "/cargo-home"))
                     (config-dst (string-append cargo-home "/config.toml")))
                (mkdir-p cargo-home)
                (copy-file (string-append source-dir "/.cargo/config")
                           config-dst)
                (substitute* config-dst
                  (("directory = \"vendor\"")
                   (string-append "directory = \"" vendor-dir "\"")))
                (setenv "CARGO_NET_OFFLINE" "true")
                (setenv "CARGO_BUILD_JOBS"
                        (number->string (parallel-job-count)))
                ;; Upstream enables fat LTO + debuginfo in [profile.release],
                ;; which exceeds 7 GiB RSS during linking; use thin LTO and
                ;; omit debuginfo (Guix strips release binaries afterward).
                (setenv "CARGO_PROFILE_RELEASE_LTO" "thin")
                (setenv "CARGO_PROFILE_RELEASE_DEBUG" "false")
                (setenv "CARGO_PROFILE_RELEASE_CODEGEN_UNITS" "16")
                (setenv "LIBCLANG_PATH"
                        (string-append (assoc-ref inputs "clang") "/lib")))))
          ;; Upstream's validate-gschema test inspects the installed schema dir,
          ;; so run meson tests after install.
          (delete 'check)
          (add-after 'install 'check
            (assoc-ref %standard-phases 'check))
          (add-after 'install 'patch-thumbnailer
            (lambda* (#:key outputs #:allow-other-keys)
              (let* ((out (assoc-ref outputs "out"))
                     (cli (string-append out "/bin/rnote-cli"))
                     (thumb (string-append out "/share/thumbnailers/rnote.thumbnailer")))
                (when (file-exists? thumb)
                  (substitute* thumb
                    (("TryExec=rnote-cli") (string-append "TryExec=" cli))
                    (("Exec=rnote-cli") (string-append "Exec=" cli))))))))))
    (native-inputs
     (list appstream
           appstream-glib
           clang
           cmake-minimal
           desktop-file-utils
           gettext-minimal
           (list glib "bin")
           (list gtk "bin")
           pkg-config
           python
           rust
           (list rust "cargo")
           shared-mime-info))
    (inputs
     (list alsa-lib
           appstream
           cairo
           glib
           gstreamer
           gtk
           libadwaita
           librsvg
           libxml2))
    (home-page "https://rnote.flxzt.net")
    (synopsis "Vector-based handwritten note-taking application")
    (description
     "Rnote is a vector-based drawing application for handwritten notes,
sketches, and PDF annotation, including @command{rnote-cli}.")
    (license license:gpl3+)))
