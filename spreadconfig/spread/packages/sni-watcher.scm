;;; Personal Guix package: sni-watcher (D-Bus StatusNotifierWatcher daemon).
;;; Compiled against Guix's libelogind instead of libsystemd.

(define-module (spread packages sni-watcher)
  #:use-module (gnu packages freedesktop)
  #:use-module (gnu packages pkg-config)
  #:use-module (guix build-system gnu)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module (guix git-download)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (sni-watcher))

(define-public sni-watcher
  (let ((commit "aa2282ab7946e00d650eb26b3daf047a67d07f40")
        (revision "0"))
    (package
      (name "sni-watcher")
      (version (git-version "0.1.0" revision commit))
      (source
       (origin
         (method url-fetch)
         (uri (string-append
               "https://github.com/SpreadZhao/sni-watcher/archive/"
               commit ".tar.gz"))
         (file-name (string-append name "-" version ".tar.gz"))
         (sha256
          (base32 "18k34ykbh3s7ylkg138qiijwahdnyqmva746axxwkxxmd7ma2i2b"))))
      (build-system gnu-build-system)
      (arguments
       (list
        #:tests? #f
        #:phases
        #~(modify-phases %standard-phases
            (delete 'configure)
            (add-before 'build 'use-libelogind
              (lambda _
                (substitute* "src/sni-watcher.c"
                  (("<systemd/sd-bus\\.h>") "<elogind/sd-bus.h>"))))
            (replace 'build
              (lambda _
                (invoke "sh" "-c"
                        (string-append
                         "gcc -std=c11 -O2 -Wall -Wextra -Werror -pedantic "
                         "$(pkg-config --cflags libelogind) "
                         "-o sni-watcher src/sni-watcher.c "
                         "$(pkg-config --libs libelogind)"))))
            (replace 'install
              (lambda* (#:key outputs #:allow-other-keys)
                (install-file "sni-watcher"
                              (string-append (assoc-ref outputs "out")
                                             "/bin")))))))
      (native-inputs (list pkg-config))
      (inputs (list elogind))
      (home-page "https://github.com/SpreadZhao/sni-watcher")
      (synopsis "D-Bus StatusNotifierWatcher daemon")
      (description
       "@command{sni-watcher} implements the @code{org.kde.StatusNotifierWatcher}
D-Bus interface using @code{libelogind} so tray items can be queried and driven
by scripts without a panel widget.")
      (license license:expat))))
