;;; Personal Guix package: psst-auth (official Linux x86_64 release binary).
;;; Provides Wayland psst-pinentry and psst-polkit-agent. Replaces the
;;; libsystemd.so.0 NEEDED entry on psst-polkit-agent with Guix's libelogind.so.0,
;;; which exports the required LIBSYSTEMD_209 and LIBSYSTEMD_213 symbols.

(define-module (spread packages psst-auth)
  #:use-module (gnu packages base)
  #:use-module (gnu packages fontutils)
  #:use-module (gnu packages freedesktop)
  #:use-module (gnu packages gcc)
  #:use-module (gnu packages gl)
  #:use-module (gnu packages vulkan)
  #:use-module (gnu packages xdisorg)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:use-module (nonguix build-system binary)
  #:export (psst-auth))

(define-public psst-auth
  (package
    (name "psst-auth")
    (version "0.2.0")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/phisch/psst/releases/download/v"
             version "/psst-v" version "-x86_64-linux.tar.gz"))
       (sha256
        (base32 "1w980s7csz8ns7p94w902i7xxa5pkz7cfm1zmh7qzdr1i3r9ay6f"))))
    (build-system binary-build-system)
    (arguments
     (list
      #:patchelf-plan
      #~'(("psst-pinentry"
           ("glibc" "gcc" "libxkbcommon" "wayland" "mesa"
            "vulkan-loader" "fontconfig-minimal" "freetype"))
          ("psst-polkit-agent"
           ("glibc" "gcc" "elogind" "libxkbcommon" "wayland" "mesa"
            "vulkan-loader" "fontconfig-minimal" "freetype")))
      #:install-plan
      #~'(("psst-pinentry" "bin/")
          ("psst-polkit-agent" "bin/")
          ("LICENSE" "share/doc/psst-auth/")
          ("LICENSE-GPL-3.0" "share/doc/psst-auth/"))
      #:phases
      #~(modify-phases %standard-phases
          (add-before 'patchelf 'use-libelogind
            (lambda _
              (invoke "patchelf" "--replace-needed"
                      "libsystemd.so.0" "libelogind.so.0"
                      "psst-polkit-agent")))
          (delete 'strip))))
    (inputs
     (list glibc
           (list gcc "lib")
           elogind
           libxkbcommon
           wayland
           mesa
           vulkan-loader
           fontconfig
           freetype))
    (supported-systems '("x86_64-linux"))
    (home-page "https://github.com/phisch/psst")
    (synopsis "Wayland authentication dialogs for GnuPG pinentry and Polkit")
    (description
     "@command{psst} provides Wayland-native authentication dialogs
(@command{psst-pinentry} and @command{psst-polkit-agent}), packaged here from
the official Linux x86_64 release binaries and retargeted from
@code{libsystemd.so.0} to @code{libelogind.so.0}.")
    (license (list license:mpl2.0 license:gpl3+))))
