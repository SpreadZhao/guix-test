;;; TextBridge Fcitx5 addon, Wi-Fi/Bluetooth servers, and ADB reverse helper.

(define-module (spread packages textbridge)
  #:use-module (gnu packages android)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages fcitx5)
  #:use-module (gnu packages freedesktop)
  #:use-module (gnu packages gawk)
  #:use-module (gnu packages glib)
  #:use-module (gnu packages pkg-config)
  #:use-module (gnu packages python)
  #:use-module (gnu packages python-xyz)
  #:use-module (guix build-system cmake)
  #:use-module (guix build-system copy)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module (guix git-download)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:use-module (guix utils)
  #:export (fcitx5-textbridge
            textbridge-server
            textbridge-adb-connect))

(define %textbridge-commit "cc938cade4a3ca2fc24440429f06f38cc4a9e0cb")
(define %textbridge-version (git-version "0.2.0" "0" %textbridge-commit))

(define %textbridge-source
  (origin
    (method url-fetch)
    (uri (string-append
          "https://github.com/SpreadZhao/textbridge/archive/"
          %textbridge-commit ".tar.gz"))
    (file-name (string-append "textbridge-" %textbridge-version ".tar.gz"))
    (sha256
     (base32 "1i4ki6cg6fg76a0ci5pxnj89103kf85wlj8jn1i2d1grhkv0662n"))))

(define-public fcitx5-textbridge
  (package
    (name "fcitx5-textbridge")
    (version %textbridge-version)
    (source %textbridge-source)
    (build-system cmake-build-system)
    (native-inputs (list pkg-config))
    ;; wtype is embedded by absolute store path into the compiled addon.
    (inputs (list fcitx5 wtype))
    (arguments
     (list
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'unpack 'chdir-addon
            (lambda _
              (chdir "textbridge/desktop/fcitx5-addon"))))))
    (home-page "https://github.com/SpreadZhao/textbridge")
    (synopsis "Fcitx5 addon for TextBridge remote text commit")
    (description
     "Fcitx5 module addon that receives text and key actions over a local
Unix datagram socket from @code{textbridge-server} and commits them to the
focused input context.")
    (license license:expat)))

(define-public textbridge-server
  (package
    (name "textbridge-server")
    (version %textbridge-version)
    (source %textbridge-source)
    (build-system copy-build-system)
    ;; Keep Python, D-Bus, and GI runtime scoped to inputs so python3 stays off user PATH.
    (inputs (list bash-minimal
                  glib
                  gobject-introspection
                  python
                  python-dbus
                  python-pygobject))
    (arguments
     (list
      #:install-plan
      #~'(("textbridge_server.py" "lib/textbridge/")
          ("textbridge_bluetooth_server.py" "lib/textbridge/")
          ("config.example.json" "share/doc/textbridge/"))
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'unpack 'chdir-server
            (lambda _
              (chdir "textbridge/desktop/server")))
          (add-before 'install 'check
            (lambda* (#:key tests? #:allow-other-keys)
              (when tests?
                ;; Keep AF_UNIX test socket paths within the 108-byte limit.
                (setenv "TMPDIR" "/tmp")
                (invoke "python3" "-B" "test_textbridge_server.py")
                (invoke "python3" "-B" "test_textbridge_bluetooth_server.py"))))
          (add-after 'install 'link-executables
            (lambda* (#:key outputs #:allow-other-keys)
              (let* ((out (assoc-ref outputs "out"))
                     (bin (string-append out "/bin"))
                     (lib (string-append out "/lib/textbridge")))
                (mkdir-p bin)
                (chmod (string-append lib "/textbridge_server.py") #o555)
                (chmod (string-append lib "/textbridge_bluetooth_server.py") #o555)
                (symlink "../lib/textbridge/textbridge_server.py"
                         (string-append bin "/textbridge-server"))
                (symlink "../lib/textbridge/textbridge_bluetooth_server.py"
                         (string-append bin "/textbridge-bluetooth-server")))))
          (add-after 'patch-shebangs 'wrap-bluetooth-server
            (lambda* (#:key outputs #:allow-other-keys)
              (let* ((out (assoc-ref outputs "out"))
                     (lib (string-append out "/lib/textbridge"))
                     (bt-py (string-append lib "/textbridge_bluetooth_server.py"))
                     (site-dir (string-append "/lib/python"
                                              #$(version-major+minor
                                                 (package-version python))
                                              "/site-packages"))
                     (pythonpath
                      (string-join
                       (map (lambda (pkg) (string-append pkg site-dir))
                            (list #$python-dbus
                                  #$python-pygobject))
                       ":"))
                     (typelib
                      (string-join
                       (map (lambda (pkg)
                              (string-append pkg "/lib/girepository-1.0"))
                            (list #$glib #$gobject-introspection))
                       ":")))
                (wrap-program bt-py
                  `("GUIX_PYTHONPATH" ":" prefix (,pythonpath))
                  `("GI_TYPELIB_PATH" ":" prefix (,typelib)))))))))
    (home-page "https://github.com/SpreadZhao/textbridge")
    (synopsis "TextBridge Wi-Fi HTTP and Bluetooth RFCOMM servers")
    (description
     "Desktop daemons that receive remote text input over Wi-Fi HTTP or
Bluetooth RFCOMM and forward it to @code{fcitx5-textbridge}.")
    (license license:expat)))

(define-public textbridge-adb-connect
  (package
    (name "textbridge-adb-connect")
    (version %textbridge-version)
    (source %textbridge-source)
    (build-system copy-build-system)
    (native-inputs (list python))
    (inputs (list bash-minimal adb gawk))
    (arguments
     (list
      #:install-plan
      #~'(("textbridge-adb-connect" "bin/"))
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'unpack 'chdir-tools
            (lambda _
              (chdir "textbridge/tools")))
          (add-before 'install 'check
            (lambda* (#:key tests? #:allow-other-keys)
              (when tests?
                (chmod "textbridge-adb-connect" #o555)
                (invoke "python3" "-B" "test_textbridge_adb_connect.py"))))
          (add-after 'install 'wrap-script
            (lambda* (#:key inputs outputs #:allow-other-keys)
              (let ((bin (string-append (assoc-ref outputs "out")
                                        "/bin/textbridge-adb-connect")))
                (chmod bin #o555)
                (wrap-program bin
                  `("PATH" ":" prefix
                    (,(string-append (assoc-ref inputs "adb") "/bin")
                     ,(string-append (assoc-ref inputs "gawk") "/bin"))))))))))
    (home-page "https://github.com/SpreadZhao/textbridge")
    (synopsis "ADB reverse tunnel helper for TextBridge USB mode")
    (description
     "Helper script that manages @command{adb reverse} tunnels for connecting
the TextBridge Android client over USB.")
    (license license:expat)))
