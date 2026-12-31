;;; Personal Guix package: Nyxt CEF AppImage extracted and launched with
;;; bubblewrap binding /lib64/ld-linux-x86-64.so.2 so the embedded SBCL core
;;; trailer inside usr/bin/nyxt remains unmodified.

(define-module (spread packages nyxt)
  #:use-module (gnu packages base)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages compression)
  #:use-module (gnu packages cups)
  #:use-module (gnu packages elf)
  #:use-module (gnu packages fontutils)
  #:use-module (gnu packages freedesktop)
  #:use-module (gnu packages gcc)
  #:use-module (gnu packages gl)
  #:use-module (gnu packages glib)
  #:use-module (gnu packages gtk)
  #:use-module (gnu packages libffi)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages nss)
  #:use-module (gnu packages virtualization)
  #:use-module (gnu packages xdisorg)
  #:use-module (gnu packages xml)
  #:use-module (gnu packages xorg)
  #:use-module (guix build-system copy)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (nyxt-cef))

(define-public nyxt-cef
  (package
    (name "nyxt")
    (version "5.4.0")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/atlas-engineer/nyxt/releases/download/"
             version "/Nyxt-" version "-x86_64.AppImage"))
       (sha256
        (base32 "15ck2s71hzpaghhf7x0hhhvr0sg3c5s55vms09z266yjslfd7lib"))))
    (build-system copy-build-system)
    (arguments
     (list
      ;; usr/bin/nyxt keeps its upstream interpreter to preserve the appended
      ;; SBCL core image; bin/nyxt binds /lib64/ld-linux-x86-64.so.2 via bwrap.
      #:validate-runpath? #f
      #:install-plan
      #~'(("squashfs-root/." "opt/nyxt")
          ("squashfs-root/nyxt.desktop" "share/applications/nyxt.desktop")
          ("squashfs-root/nyxt.png" "share/icons/hicolor/256x256/apps/nyxt.png"))
      #:modules '((guix build copy-build-system)
                  (guix build utils)
                  (ice-9 binary-ports)
                  (rnrs bytevectors))
      #:phases
      #~(modify-phases %standard-phases
          (replace 'unpack
            (lambda* (#:key inputs source #:allow-other-keys)
              ;; Compute Type 2 AppImage SquashFS offset from ELF64 section
              ;; header table end: e_shoff + e_shentsize * e_shnum.
              (let* ((hdr (call-with-input-file source
                            (lambda (p) (get-bytevector-n p 64))
                            #:binary #t))
                     (e-shoff (bytevector-u64-ref hdr 40 (endianness little)))
                     (e-shentsize (bytevector-u16-ref hdr 58 (endianness little)))
                     (e-shnum (bytevector-u16-ref hdr 60 (endianness little)))
                     (offset (+ e-shoff (* e-shentsize e-shnum))))
                (invoke (search-input-file inputs "/bin/unsquashfs")
                        "-no-xattrs"
                        "-o" (number->string offset)
                        "-d" "squashfs-root"
                        source))))
          (add-after 'install 'patch-and-wrap
            (lambda* (#:key inputs outputs #:allow-other-keys)
              (let* ((out (assoc-ref outputs "out"))
                     (opt (string-append out "/opt/nyxt"))
                     (patchelf (search-input-file inputs "/bin/patchelf"))
                     (loader (search-input-file inputs "/lib/ld-linux-x86-64.so.2"))
                     (bwrap (search-input-file inputs "/bin/bwrap"))
                     (runtime-lib-dirs
                      (list #$(file-append alsa-lib "/lib")
                            #$(file-append at-spi2-core "/lib")
                            #$(file-append cairo "/lib")
                            #$(file-append cups "/lib")
                            #$(file-append dbus "/lib")
                            #$(file-append eudev "/lib")
                            #$(file-append expat "/lib")
                            #$(file-append fontconfig "/lib")
                            #$(file-append freetype "/lib")
                            (string-append #$gcc:lib "/lib")
                            #$(file-append glib "/lib")
                            #$(file-append glibc "/lib")
                            #$(file-append libdrm "/lib")
                            #$(file-append libffi "/lib")
                            #$(file-append libx11 "/lib")
                            #$(file-append libxcb "/lib")
                            #$(file-append libxcomposite "/lib")
                            #$(file-append libxdamage "/lib")
                            #$(file-append libxext "/lib")
                            #$(file-append libxfixes "/lib")
                            #$(file-append libxkbcommon "/lib")
                            #$(file-append libxrandr "/lib")
                            #$(file-append mesa "/lib")
                            #$(file-append nspr "/lib")
                            (string-append #$(file-append nss "/lib") "/nss")
                            #$(file-append pango "/lib")
                            #$(file-append wayland "/lib")
                            #$(file-append zlib "/lib")))
                     (bundled-lib-dirs
                      (list (string-append opt "/usr/lib")
                            (string-append opt "/usr/lib/cef")))
                     (rpath (string-join (append bundled-lib-dirs runtime-lib-dirs) ":")))
                (for-each
                 (lambda (file)
                   (when (and (eq? (stat:type (lstat file)) 'regular)
                              (elf-file? file)
                              (not (string-suffix? "/usr/bin/nyxt" file))
                              (not (string-suffix? "/chrome-sandbox" file)))
                     (let ((perms (stat:perms (lstat file))))
                       (chmod file (logior perms #o200))
                       (when (zero? (system* patchelf "--print-needed" file))
                         (when (zero? (system* patchelf "--print-interpreter" file))
                           (invoke patchelf "--set-interpreter" loader file))
                         (invoke patchelf "--set-rpath" rpath file))
                       (chmod file perms))))
                 (find-files opt))
                (mkdir-p (string-append out "/bin"))
                (let ((wrapper (string-append out "/bin/nyxt")))
                  (call-with-output-file wrapper
                    (lambda (port)
                      (format port "#!~a~%"
                              (search-input-file inputs "/bin/sh"))
                      (format port "export APPDIR=~s~%" opt)
                      (format port "export APPIMAGE_PATH=~s~%" opt)
                      (format port "export CL_CEF_LIBRARY=~s~%"
                              (string-append opt "/usr/lib/cef/libcl-cef.so"))
                      (format port "export CL_CLIPBOARD_LIBRARY=~s~%"
                              (string-append opt "/usr/bin/libcl-clipboard.so"))
                      (format port "export LIBGHOSTTY_VT=~s~%"
                              (string-append opt "/usr/lib/libghostty-vt.so.1"))
                      (format port "export LD_LIBRARY_PATH=\"~a${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}\"~%"
                              rpath)
                      (format port
                              "if [ -z \"${FONTCONFIG_FILE:-}\" ]; then
  for fc in \"$HOME/.guix-home/profile/etc/fonts/fonts.conf\" ~s; do
    if [ -f \"$fc\" ]; then
      export FONTCONFIG_FILE=\"$fc\"
      break
    fi
  done
fi~%"
                              #$(file-append fontconfig "/etc/fonts/fonts.conf"))
                      (display
                       "if [ -z \"${SSL_CERT_FILE:-}\" ]; then
  for bundle in /etc/ssl/certs/ca-certificates.crt \"$APPDIR/usr/ssl/cert.pem\"; do
    if [ -f \"$bundle\" ]; then
      export SSL_CERT_FILE=\"$bundle\"
      break
    fi
  done
fi\n"
                       port)
                      (format port
                              "exec ~s --dev-bind /dev /dev --proc /proc --ro-bind /gnu /gnu --ro-bind /etc /etc --ro-bind-try /bin /bin --ro-bind-try /usr /usr --ro-bind /sys /sys --bind /home /home --bind /run /run --bind /tmp /tmp --bind /var /var --bind-try /media /media --bind-try /mnt /mnt --ro-bind ~s /lib64/ld-linux-x86-64.so.2 -- ~s \"$@\"~%"
                              bwrap loader (string-append opt "/usr/bin/nyxt"))))
                  (chmod wrapper #o555)))))
          (delete 'strip))))
    (native-inputs (list patchelf squashfs-tools))
    (inputs
     (list alsa-lib
           at-spi2-core
           bash-minimal
           bubblewrap
           cairo
           cups
           dbus
           eudev
           expat
           fontconfig
           freetype
           (list gcc "lib")
           glib
           glibc
           libdrm
           libffi
           libx11
           libxcb
           libxcomposite
           libxdamage
           libxext
           libxfixes
           libxkbcommon
           libxrandr
           mesa
           nspr
           nss
           pango
           wayland
           zlib))
    (supported-systems '("x86_64-linux"))
    (home-page "https://nyxt-browser.com")
    (synopsis "Keyboard-driven web browser extensible in Common Lisp")
    (description
     "Nyxt is a keyboard-driven web browser extensible in Common Lisp,
packaged from the official CEF AppImage release.")
    (license license:bsd-3)))
