;;; Personal Guix package: Ryubing (Ryujinx fork) packaged from the official
;;; Linux x64 release and launched with bubblewrap binding
;;; /lib64/ld-linux-x86-64.so.2 so the .NET single-file bundle inside Ryujinx
;;; remains unmodified.

(define-module (spread packages ryubing)
  #:use-module (gnu packages audio)
  #:use-module (gnu packages base)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages compression)
  #:use-module (gnu packages elf)
  #:use-module (gnu packages fontutils)
  #:use-module (gnu packages freedesktop)
  #:use-module (gnu packages gcc)
  #:use-module (gnu packages gl)
  #:use-module (gnu packages glib)
  #:use-module (gnu packages gtk)
  #:use-module (gnu packages icu4c)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages pulseaudio)
  #:use-module (gnu packages tls)
  #:use-module (gnu packages virtualization)
  #:use-module (gnu packages vulkan)
  #:use-module (gnu packages xdisorg)
  #:use-module (gnu packages xorg)
  #:use-module (guix build-system copy)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (ryubing))

(define-public ryubing
  (package
    (name "ryubing")
    (version "1.4.0")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://git.ryujinx.app/projects/Ryubing/releases/download/"
             version "/ryujinx-" version "-linux_x64.tar.gz"))
       (sha256
        (base32 "1fgf0y9s2dj2qs5l7ffsbkzs7az5ygm8laxra22vpxba0grakyx1"))))
    (build-system copy-build-system)
    (arguments
     (list
      ;; opt/ryubing/Ryujinx is a .NET single-file bundle with an appended
      ;; payload; keep its ELF untouched and bind /lib64/ld-linux-x86-64.so.2
      ;; inside bubblewrap.
      #:validate-runpath? #f
      #:install-plan
      #~'(("." "opt/ryubing")
          ("mime/Ryujinx.xml" "share/mime/packages/Ryujinx.xml"))
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'install 'patch-and-wrap
            (lambda* (#:key inputs outputs #:allow-other-keys)
              (let* ((out (assoc-ref outputs "out"))
                     (opt (string-append out "/opt/ryubing"))
                     (patchelf (search-input-file inputs "/bin/patchelf"))
                     (loader (search-input-file inputs "/lib/ld-linux-x86-64.so.2"))
                     (bwrap (search-input-file inputs "/bin/bwrap"))
                     (runtime-lib-dirs
                      (list opt
                            #$(file-append alsa-lib "/lib")
                            #$(file-append dbus "/lib")
                            #$(file-append eudev "/lib")
                            #$(file-append fontconfig "/lib")
                            #$(file-append freetype "/lib")
                            (string-append #$gcc:lib "/lib")
                            #$(file-append gdk-pixbuf "/lib")
                            #$(file-append glib "/lib")
                            #$(file-append glibc "/lib")
                            #$(file-append gtk+ "/lib")
                            #$(file-append icu4c "/lib")
                            #$(file-append jack-2 "/lib")
                            #$(file-append libdrm "/lib")
                            #$(file-append libglvnd "/lib")
                            #$(file-append libx11 "/lib")
                            #$(file-append libxcb "/lib")
                            #$(file-append libxcursor "/lib")
                            #$(file-append libxext "/lib")
                            #$(file-append libxi "/lib")
                            #$(file-append libxkbcommon "/lib")
                            #$(file-append libxrandr "/lib")
                            #$(file-append (this-package-input "mesa") "/lib")
                            #$(file-append openal "/lib")
                            #$(file-append openssl "/lib")
                            #$(file-append pulseaudio "/lib")
                            #$(file-append vulkan-loader "/lib")
                            #$(file-append wayland "/lib")
                            #$(file-append zlib "/lib")))
                     (rpath (string-join runtime-lib-dirs ":")))
                (for-each
                 (lambda (file)
                   (when (and (eq? (stat:type (lstat file)) 'regular)
                              (elf-file? file)
                              (not (string-suffix? "/Ryujinx" file)))
                     (let ((perms (stat:perms (lstat file))))
                       (chmod file (logior perms #o200))
                       (when (zero? (system* patchelf "--print-needed" file))
                         (invoke patchelf "--set-rpath" rpath file))
                       (chmod file perms))))
                 (find-files opt))
                (mkdir-p (string-append out "/bin"))
                (let ((wrapper (string-append out "/bin/Ryujinx")))
                  (call-with-output-file wrapper
                    (lambda (port)
                      (format port "#!~a~%"
                              (search-input-file inputs "/bin/sh"))
                      (display "export LANG=C.UTF-8\n" port)
                      (display "export DOTNET_EnableAlternateStackCheck=1\n" port)
                      (format port "export LD_LIBRARY_PATH=\"${LD_LIBRARY_PATH:+$LD_LIBRARY_PATH:}~a\"~%"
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
                       "if [ -z \"${SSL_CERT_FILE:-}\" ] && [ -f /etc/ssl/certs/ca-certificates.crt ]; then
  export SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt
fi\n"
                       port)
                      (format port
                              "exec ~s --dev-bind /dev /dev --proc /proc --ro-bind /gnu /gnu --ro-bind /etc /etc --ro-bind-try /bin /bin --ro-bind-try /usr /usr --ro-bind /sys /sys --bind /home /home --bind /run /run --bind /tmp /tmp --bind /var /var --bind-try /data /data --bind-try /media /media --bind-try /mnt /mnt --ro-bind ~s /lib64/ld-linux-x86-64.so.2 -- ~s \"$@\"~%"
                              bwrap loader (string-append opt "/Ryujinx"))))
                  (chmod wrapper #o555)
                  (symlink "Ryujinx" (string-append out "/bin/ryubing")))
                (mkdir-p (string-append out "/share/applications"))
                (call-with-output-file
                    (string-append out "/share/applications/ryubing.desktop")
                  (lambda (port)
                    (display
                     (string-append
                      "[Desktop Entry]\n"
                      "Type=Application\n"
                      "Name=Ryubing\n"
                      "GenericName=Nintendo Switch Emulator\n"
                      "Comment=Nintendo Switch emulator (Ryubing fork of Ryujinx)\n"
                      "Exec=" out "/bin/Ryujinx %f\n"
                      "Categories=Game;Emulator;\n"
                      "MimeType=application/x-nx-nro;application/x-nx-nso;application/x-nx-nsp;application/x-nx-xci;\n"
                      "Terminal=false\n")
                     port))))))
          (delete 'strip))))
    (native-inputs (list patchelf))
    (inputs
     (list alsa-lib
           bash-minimal
           bubblewrap
           dbus
           eudev
           fontconfig
           freetype
           (list gcc "lib")
           gdk-pixbuf
           glib
           glibc
           gtk+
           icu4c
           jack-2
           libdrm
           libglvnd
           libx11
           libxcb
           libxcursor
           libxext
           libxi
           libxkbcommon
           libxrandr
           mesa
           openal
           openssl
           pulseaudio
           vulkan-loader
           wayland
           zlib))
    (supported-systems '("x86_64-linux"))
    (home-page "https://ryujinx.app")
    (synopsis "Nintendo Switch emulator (Ryubing fork of Ryujinx)")
    (description
     "Ryubing is a community-maintained fork of the Ryujinx Nintendo Switch
emulator, packaged from the official Linux x64 release.")
    (license license:expat)))
