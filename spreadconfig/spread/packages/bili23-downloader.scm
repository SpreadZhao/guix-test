;;; Personal Guix package: bili23-downloader (official portable Linux x86_64
;;; release patched against Guix system libraries).

(define-module (spread packages bili23-downloader)
  #:use-module (gnu packages base)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages compression)
  #:use-module (gnu packages elf)
  #:use-module (gnu packages fontutils)
  #:use-module (gnu packages freedesktop)
  #:use-module (gnu packages gcc)
  #:use-module (gnu packages gl)
  #:use-module (gnu packages glib)
  #:use-module (gnu packages kerberos)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages sqlite)
  #:use-module (gnu packages xdisorg)
  #:use-module (gnu packages xorg)
  #:use-module (guix build-system copy)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (bili23-downloader))

(define %bili23-version "2.22.1")

(define %bili23-icon
  (origin
    (method url-fetch)
    (uri (string-append
          "https://raw.githubusercontent.com/ScottSloan/Bili23-Downloader/v"
          %bili23-version "/assets/app.svg"))
    (file-name (string-append "bili23-downloader-" %bili23-version ".svg"))
    (sha256
     (base32 "0ycy6jpxqykrq9ghvsh79sv3c967ymndcccimrs9g9dzkarxvjvy"))))

(define-public bili23-downloader
  (package
    (name "bili23-downloader")
    (version %bili23-version)
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/ScottSloan/Bili23-Downloader/releases/download/v"
             version "/Bili23-Downloader_" version "_linux_amd64_portable.tar.gz"))
       (sha256
        (base32 "04mxi6fa3v95x62pcbm60rqb0gjrrah87iy0q93qlwais8jm32fj"))))
    (build-system copy-build-system)
    (arguments
     (list
      #:install-plan
      #~'(("." "opt/bili23-downloader"))
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'install 'clean-and-patch-elfs
            (lambda* (#:key inputs outputs #:allow-other-keys)
              (let* ((out (assoc-ref outputs "out"))
                     (opt (string-append out "/opt/bili23-downloader"))
                     (patchelf (search-input-file inputs "/bin/patchelf"))
                     (loader (search-input-file inputs "/lib/ld-linux-x86-64.so.2"))
                     (runtime-lib-dirs
                      (list #$(file-append bzip2 "/lib")
                            #$(file-append dbus "/lib")
                            #$(file-append fontconfig "/lib")
                            #$(file-append freetype "/lib")
                            (string-append #$gcc:lib "/lib")
                            #$(file-append glib "/lib")
                            #$(file-append glibc "/lib")
                            #$(file-append libdrm "/lib")
                            #$(file-append libx11 "/lib")
                            #$(file-append libxcb "/lib")
                            #$(file-append libxkbcommon "/lib")
                            #$(file-append mesa "/lib")
                            #$(file-append mit-krb5 "/lib")
                            #$(file-append sqlite "/lib")
                            (string-append #$util-linux:lib "/lib")
                            #$(file-append wayland "/lib")
                            #$(file-append xcb-util "/lib")
                            #$(file-append xcb-util-cursor "/lib")
                            #$(file-append xcb-util-image "/lib")
                            #$(file-append xcb-util-keysyms "/lib")
                            #$(file-append xcb-util-renderutil "/lib")
                            #$(file-append xcb-util-wm "/lib")
                            #$(file-append xz "/lib")
                            #$(file-append zlib "/lib")
                            (string-append #$zstd:lib "/lib")))
                     (bundled-lib-dirs
                      (filter file-exists?
                              (list
                               (string-append opt "/runtime/lib")
                               (string-append opt "/runtime/lib/python3.13/site-packages/PySide6")
                               (string-append opt "/runtime/lib/python3.13/site-packages/PySide6/Qt/lib")
                               (string-append opt "/runtime/lib/python3.13/site-packages/shiboken6"))))
                     (rpath (string-join (append bundled-lib-dirs runtime-lib-dirs) ":")))
                ;; Make extracted tree writable for patchelf and cleanup.
                (for-each (lambda (file)
                            (when (not (eq? (stat:type (lstat file)) 'symlink))
                              (chmod file (logior (stat:perms (lstat file)) #o200))))
                          (find-files opt #:directories? #t))
                ;; Remove unused plugins whose external deps are omitted from
                ;; the portable release or conflict with bundled Qt6 symbols.
                (for-each (lambda (rel)
                            (let ((path (string-append opt "/" rel)))
                              (when (file-exists? path)
                                (delete-file path))))
                          '("runtime/lib/python3.13/site-packages/PySide6/Qt/plugins/platformthemes/libqgtk3.so"
                            "runtime/lib/python3.13/site-packages/PySide6/Qt/plugins/imageformats/libqpdf.so"
                            "runtime/lib/python3.13/site-packages/PySide6/Qt/plugins/platforminputcontexts/libqtvirtualkeyboardplugin.so"))
                (chmod (string-append opt "/bili23-downloader") #o555)
                (chmod (string-append opt "/bundle/ffmpeg") #o555)
                ;; Patch dynamically linked ELF binaries and shared objects inside opt/.
                (for-each
                 (lambda (file)
                   (when (and (eq? (stat:type (lstat file)) 'regular)
                              (elf-file? file))
                     (let ((perms (stat:perms (lstat file))))
                       (chmod file (logior perms #o200))
                       ;; Skip static ELFs such as bundle/ffmpeg (no PT_DYNAMIC).
                       (when (zero? (system* patchelf "--print-needed" file))
                         (when (zero? (system* patchelf "--print-interpreter" file))
                           (invoke patchelf "--set-interpreter" loader file))
                         (invoke patchelf "--set-rpath" rpath file))
                       (chmod file perms))))
                 (find-files opt))
                ;; Create launcher wrapper that chdirs into opt/.
                (mkdir-p (string-append out "/bin"))
                (let ((wrapper (string-append out "/bin/bili23-downloader")))
                  (call-with-output-file wrapper
                    (lambda (port)
                      (format port "#!~a~%"
                              (search-input-file inputs "/bin/sh"))
                      (format port "cd ~s~%" opt)
                      (format port "exec ~s \"$@\"~%"
                              (string-append opt "/bili23-downloader"))))
                  (chmod wrapper #o555))
                ;; Install desktop entry and icon.
                (let ((icon-dir (string-append out "/share/icons/hicolor/scalable/apps"))
                      (apps-dir (string-append out "/share/applications")))
                  (mkdir-p icon-dir)
                  (mkdir-p apps-dir)
                  (copy-file #$%bili23-icon
                             (string-append icon-dir "/bili23-downloader.svg"))
                  (call-with-output-file
                      (string-append apps-dir "/bili23-downloader.desktop")
                    (lambda (port)
                      (display
                       "[Desktop Entry]\n\
Type=Application\n\
Name=Bili23 Downloader\n\
GenericName=Bilibili Video Downloader\n\
Comment=Cross-platform Bilibili video downloader\n\
Exec=bili23-downloader %U\n\
Icon=bili23-downloader\n\
Categories=AudioVideo;Network;\n"
                       port)))))))
          ;; Prebuilt portable release: skip stripping to preserve bundled .so layout.
          (delete 'strip))))
    (native-inputs (list patchelf))
    (inputs
     (list bash-minimal
           bzip2
           dbus
           fontconfig
           freetype
           (list gcc "lib")
           glib
           glibc
           libdrm
           libx11
           libxcb
           libxkbcommon
           mesa
           mit-krb5
           sqlite
           (list util-linux "lib")
           wayland
           xcb-util
           xcb-util-cursor
           xcb-util-image
           xcb-util-keysyms
           xcb-util-renderutil
           xcb-util-wm
           xz
           zlib
           (list zstd "lib")))
    (supported-systems '("x86_64-linux"))
    (home-page "https://github.com/ScottSloan/Bili23-Downloader")
    (synopsis "Cross-platform Bilibili video downloader")
    (description
     "Bili23 Downloader is a Qt-based desktop application for downloading
videos, live streams, and audio from Bilibili.")
    (license license:gpl3)))
