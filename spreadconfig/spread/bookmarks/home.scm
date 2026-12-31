;;; Browser bookmarks seeding Guix Home activation.
;;; Seeds initial Nyxt and Chromium bookmarks once from
;;; ~/.password-store/bookmarks/bookmarks.json without putting python3 on PATH.

(define-module (spread bookmarks home)
  #:use-module (gnu home services)
  #:use-module (gnu packages python)
  #:use-module (guix gexp)
  #:export (bookmarks-home-services))

(define (bookmarks-home-services)
  (list
   (simple-service 'spread-bookmarks-seed
                   home-activation-service-type
                   #~(let* ((non-empty-env
                             (lambda (name)
                               (let ((val (getenv name)))
                                 (and val (not (string-null? val)) val))))
                            (home (or (non-empty-env "HOME")
                                      (passwd:dir (getpwuid (getuid)))))
                            (xdg-data (or (non-empty-env "XDG_DATA_HOME")
                                          (string-append home "/.local/share")))
                            (xdg-config (or (non-empty-env "XDG_CONFIG_HOME")
                                            (string-append home "/.config")))
                            (source (string-append
                                     home "/.password-store/bookmarks/bookmarks.json"))
                            (nyxt (string-append xdg-data "/nyxt/bookmarks.lisp"))
                            (chromium (string-append xdg-config "/chromium")))
                       (system* #$(file-append python "/bin/python3")
                                "-B"
                                #$(local-file "seed.py")
                                source
                                nyxt
                                chromium)))))
