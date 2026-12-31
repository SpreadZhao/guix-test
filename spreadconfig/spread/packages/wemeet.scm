;;; Personal Guix package: Tencent Meeting (WeMeet) Linux amd64 .deb with
;;; coroutine resume binary patch and Wayland compatibility LD_PRELOAD shims.

(define-module (spread packages wemeet)
  #:use-module (gnu packages base)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages compression)
  #:use-module (gnu packages curl)
  #:use-module (gnu packages debian)
  #:use-module (gnu packages elf)
  #:use-module (gnu packages fontutils)
  #:use-module (gnu packages freedesktop)
  #:use-module (gnu packages gcc)
  #:use-module (gnu packages gl)
  #:use-module (gnu packages glib)
  #:use-module (gnu packages gnupg)
  #:use-module (gnu packages gtk)
  #:use-module (gnu packages kerberos)
  #:use-module (gnu packages libidn)
  #:use-module (gnu packages libunwind)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages networking)
  #:use-module (gnu packages nss)
  #:use-module (gnu packages openldap)
  #:use-module (gnu packages pkg-config)
  #:use-module (gnu packages pulseaudio)
  #:use-module (gnu packages tls)
  #:use-module (gnu packages web)
  #:use-module (gnu packages xdisorg)
  #:use-module (gnu packages xorg)
  #:use-module (guix build-system copy)
  #:use-module (guix build-system gnu)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (wemeet))

(define %wemeet-wrap-c
  (origin
    (method url-fetch)
    (uri "https://aur.archlinux.org/cgit/aur.git/plain/wrap.c?h=wemeet-bin&id=8f03fbc4d5ae263ed7e670473886cfa1c146aecc")
    (file-name "libwemeetwrap-wrap.c")
    (sha256
     (base32 "0g6lzqa8ymhcv8jr5w9kaj8vdk8944wwps74jrrnc6pwr7ab85wg"))))

(define wemeet-shims
  (package
    (name "wemeet-shims")
    (version "0.1")
    (source #f)
    (build-system gnu-build-system)
    (arguments
     (list
      #:tests? #f
      #:modules '((guix build gnu-build-system)
                  (guix build utils)
                  (ice-9 popen))
      #:phases
      #~(modify-phases %standard-phases
          (delete 'unpack)
          (delete 'configure)
          (replace 'build
            (lambda _
              (let ((pkg-config (lambda (flag pkg)
                                  (let* ((p (open-pipe* OPEN_READ
                                                        "pkg-config" flag pkg))
                                         (s (string-trim-both
                                             (let loop ((acc '()))
                                               (let ((ch (read-char p)))
                                                 (if (eof-object? ch)
                                                     (list->string (reverse acc))
                                                     (loop (cons ch acc))))))))
                                    (close-pipe p)
                                    (filter (lambda (x) (not (string-null? x)))
                                            (string-split s #\space))))))
                (apply invoke "gcc" "-O2" "-Wall" "-Wextra" "-fPIC" "-shared"
                       "-D" "WRAP_FORCE_SINK_HARDWARE"
                       "-o" "libwemeetwrap.so" #$%wemeet-wrap-c
                       (append (pkg-config "--cflags" "openssl")
                               (pkg-config "--libs" "openssl")
                               (pkg-config "--cflags" "libpulse")
                               (pkg-config "--libs" "libpulse")))
                (invoke "gcc" "-O2" "-Wall" "-Wextra" "-fPIC" "-shared"
                        "-o" "libwemeet-x11-fix.so"
                        #$(local-file "wemeet/wemeet-x11-fix.c")
                        "-ldl" "-lX11")
                (invoke "gcc" "-O2" "-Wall" "-Wextra" "-fPIC" "-shared"
                        "-o" "libwemeet-camera-fix.so"
                        #$(local-file "wemeet/wemeet-camera-fix.c")
                        "-ldl" "-lEGL" "-lX11"))))
          (replace 'install
            (lambda* (#:key outputs #:allow-other-keys)
              (let ((lib (string-append (assoc-ref outputs "out") "/lib")))
                (mkdir-p lib)
                (install-file "libwemeetwrap.so" lib)
                (install-file "libwemeet-x11-fix.so" lib)
                (install-file "libwemeet-camera-fix.so" lib)))))))
    (native-inputs (list pkg-config))
    (inputs (list libx11 mesa openssl pulseaudio))
    (home-page "https://meeting.tencent.com")
    (synopsis "Wayland and audio LD_PRELOAD compatibility shims for WeMeet")
    (description
     "Shared-library LD_PRELOAD shims fixing Wayland XSetInputFocus crashes,
EGL camera preview rendering, and PulseAudio hardware sink detection in WeMeet.")
    (license license:expat)))

(define-public wemeet
  (package
    (name "wemeet")
    (version "3.26.10.401")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://updatecdn.meeting.qq.com/cos/72e0e0023e1d1e6d4123fba28821aea1/"
             "TencentMeeting_0300000000_" version
             "_x86_64_default.publish.officialwebsite.deb"))
       (sha256
        (base32 "1bxcwqpkwxsq054iiizp02dcpijhcszyw4wqps8yzh09j817pwvh"))))
    (build-system copy-build-system)
    (arguments
     (list
      #:validate-runpath? #f
      #:install-plan
      #~'(("release/opt/wemeet/." "app/wemeet")
          ("release/usr/share/." "share"))
      #:modules '((guix build copy-build-system)
                  (guix build utils)
                  (ice-9 binary-ports)
                  (rnrs bytevectors))
      #:phases
      #~(modify-phases %standard-phases
          (replace 'unpack
            (lambda* (#:key inputs source #:allow-other-keys)
              (invoke (search-input-file inputs "/bin/dpkg-deb")
                      "-x" source "release")))
          (add-after 'install 'patch-and-wrap
            (lambda* (#:key inputs outputs #:allow-other-keys)
              (let* ((out (assoc-ref outputs "out"))
                     (app (string-append out "/app/wemeet"))
                     (patchelf (search-input-file inputs "/bin/patchelf"))
                     (loader (search-input-file inputs "/lib/ld-linux-x86-64.so.2"))
                     (shims (assoc-ref inputs "wemeet-shims"))
                     (runtime-lib-dirs
                      (list #$(file-append alsa-lib "/lib")
                            #$(file-append curl "/lib")
                            #$(file-append dbus "/lib")
                            #$(file-append eudev "/lib")
                            #$(file-append fontconfig "/lib")
                            #$(file-append freetype "/lib")
                            (string-append #$gcc:lib "/lib")
                            #$(file-append glib "/lib")
                            #$(file-append glibc "/lib")
                            #$(file-append harfbuzz "/lib")
                            #$(file-append libdrm "/lib")
                            #$(file-append libgcrypt "/lib")
                            #$(file-append libice "/lib")
                            #$(file-append libidn2 "/lib")
                            #$(file-append libpsl "/lib")
                            #$(file-append libsm "/lib")
                            #$(file-append libunwind "/lib")
                            #$(file-append libx11 "/lib")
                            #$(file-append libxcb "/lib")
                            #$(file-append libxdamage "/lib")
                            #$(file-append libxext "/lib")
                            #$(file-append libxkbcommon "/lib")
                            #$(file-append libxrandr "/lib")
                            #$(file-append libxtst "/lib")
                            #$(file-append mesa "/lib")
                            #$(file-append mit-krb5 "/lib")
                            (string-append #$nghttp2:lib "/lib")
                            #$(file-append nspr "/lib")
                            (string-append #$(file-append nss "/lib") "/nss")
                            #$(file-append openldap "/lib")
                            #$(file-append openssl "/lib")
                            #$(file-append pulseaudio "/lib")
                            #$(file-append rtmpdump "/lib")
                            #$(file-append wayland "/lib")
                            #$(file-append zlib "/lib")))
                     (rpath (string-join (cons (string-append app "/lib")
                                               runtime-lib-dirs)
                                         ":")))
                (for-each (lambda (file)
                            (when (not (eq? (stat:type (lstat file)) 'symlink))
                              (chmod file (logior (stat:perms (lstat file)) #o200))))
                          (find-files app #:directories? #t))
                ;; Bundled libcurl links against retired OpenSSL 1.1.
                (let ((old-curl (string-append app "/lib/libcurl.so")))
                  (when (file-exists? old-curl)
                    (delete-file old-curl)))
                ;; Binary patch at co_jump_to_link (cmp rdi, 0 -> cmp r12, 0)
                ;; matching nixpkgs wemeet 3.26.10.401.
                (let ((base-so (string-append app "/lib/libwemeet_base.so")))
                  (chmod base-so #o755)
                  (let ((port (open-file base-so "r+b")))
                    (seek port #x94c833 SEEK_SET)
                    (put-bytevector port #vu8(#x49 #x83 #xfc #x00))
                    (close-port port)))
                ;; Patch dynamic ELFs under app/wemeet.
                (for-each
                 (lambda (file)
                   (when (and (eq? (stat:type (lstat file)) 'regular)
                              (elf-file? file))
                     (let ((perms (stat:perms (lstat file))))
                       (chmod file (logior perms #o200))
                       (when (zero? (system* patchelf "--print-needed" file))
                         (when (zero? (system* patchelf "--print-interpreter" file))
                           (invoke patchelf "--set-interpreter" loader file))
                         (invoke patchelf "--set-rpath" rpath file))
                       (chmod file perms))))
                 (find-files app))
                ;; Patch qt.conf and symlinks expected relative to lib/.
                (substitute* (string-append app "/bin/qt.conf")
                  (("Prefix = \\.\\./") (string-append "Prefix = " app "/lib")))
                (for-each
                 (lambda (pair)
                   (let ((target (string-append app "/" (car pair)))
                         (link (string-append app "/" (cdr pair))))
                     (when (and (file-exists? target)
                                (not (file-exists? link)))
                       (symlink target link))))
                 '(("bin/raw/xcast.conf" . "bin/xcast.conf")
                   ("plugins" . "lib/plugins")
                   ("resources" . "lib/resources")
                   ("translations" . "lib/translations")))
                ;; Install icons and fix desktop entry.
                (let ((icon-dir (string-append out "/share/icons/hicolor/scalable/apps"))
                      (desktop (string-append out "/share/applications/wemeetapp.desktop")))
                  (mkdir-p icon-dir)
                  (when (file-exists? (string-append app "/wemeet.svg"))
                    (copy-file (string-append app "/wemeet.svg")
                               (string-append icon-dir "/wemeet.svg")))
                  (when (file-exists? desktop)
                    (chmod desktop #o644)
                    (substitute* desktop
                      (("/opt/wemeet/wemeetapp.sh") "wemeet")
                      (("/opt/wemeet/wemeet.svg") "wemeet"))))
                ;; Create wemeet and wemeet-xwayland wrappers.
                (mkdir-p (string-append out "/bin"))
                (let ((write-wrapper
                       (lambda (name xwayland?)
                         (let ((wrapper (string-append out "/bin/" name)))
                           (call-with-output-file wrapper
                             (lambda (port)
                               (format port "#!~a~%"
                                       (search-input-file inputs "/bin/sh"))
                               (format port "export LP_NUM_THREADS=2~%")
                               (format port "export QT_STYLE_OVERRIDE=fusion~%")
                               (format port "export IBUS_USE_PORTAL=1~%")
                               (format port "export XKB_CONFIG_ROOT=~s~%"
                                       #$(file-append xkeyboard-config "/share/X11/xkb"))
                               (format port "export LD_LIBRARY_PATH=\"~a${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}\"~%"
                                       (string-append app "/lib:"
                                                      #$(file-append libxext "/lib") ":"
                                                      #$(file-append libxdamage "/lib") ":"
                                                      #$(file-append libxrandr "/lib")))
                               (format port "export PATH=\"~a:$PATH\"~%"
                                       (string-append app "/bin"))
                               (format port "export QT_PLUGIN_PATH=\"~a${QT_PLUGIN_PATH:+:$QT_PLUGIN_PATH}\"~%"
                                       (string-append app "/plugins"))
                               (format port
                                       "if [ -z \"${FONTCONFIG_FILE:-}\" ]; then
  for fc in \"$HOME/.guix-home/profile/etc/fonts/fonts.conf\" ~s; do
    if [ -f \"$fc\" ]; then export FONTCONFIG_FILE=\"$fc\"; break; fi
  done
fi~%"
                                       #$(file-append fontconfig "/etc/fonts/fonts.conf"))
                               (if xwayland?
                                   (begin
                                     (display "export XDG_SESSION_TYPE=x11\nexport QT_QPA_PLATFORM=xcb\nunset WAYLAND_DISPLAY\n" port)
                                     (format port "export LD_PRELOAD=\"~a/lib/libwemeetwrap.so${LD_PRELOAD:+:$LD_PRELOAD}\"~%"
                                             shims))
                                   (format port "export LD_PRELOAD=\"~a/lib/libwemeetwrap.so:~a/lib/libwemeet-x11-fix.so:~a/lib/libwemeet-camera-fix.so${LD_PRELOAD:+:$LD_PRELOAD}\"~%"
                                           shims shims shims))
                               (format port "exec ~s \"$@\"~%"
                                       (string-append app "/bin/wemeetapp"))))
                           (chmod wrapper #o555)))))
                  (write-wrapper "wemeet" #f)
                  (write-wrapper "wemeet-xwayland" #t)))))
          (delete 'strip))))
    (native-inputs (list dpkg patchelf))
    (inputs
     (list alsa-lib
           bash-minimal
           curl
           dbus
           eudev
           fontconfig
           freetype
           (list gcc "lib")
           glib
           glibc
           harfbuzz
           libdrm
           libgcrypt
           libice
           libidn2
           libpsl
           libsm
           libunwind
           libx11
           libxcb
           libxdamage
           libxext
           libxkbcommon
           libxrandr
           libxtst
           mesa
           mit-krb5
           (list nghttp2 "lib")
           nspr
           nss
           openldap
           openssl
           pulseaudio
           rtmpdump
           wayland
           wemeet-shims
           xkeyboard-config
           zlib))
    (supported-systems '("x86_64-linux"))
    (home-page "https://wemeet.qq.com")
    (synopsis "Tencent Meeting video conferencing client")
    (description
     "Tencent Meeting (WeMeet) desktop client packaged from the official
Linux amd64 release with Wayland and coroutine compatibility fixes.")
    (license (license:non-copyleft "https://meeting.tencent.com"))))
