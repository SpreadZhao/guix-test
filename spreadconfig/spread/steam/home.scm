;;; Steam Guix Home layer (Nonguix FHS container wrapped with
;;; STEAM_FORCE_CLIENT=steamrt64).

(define-module (spread steam home)
  #:use-module (gnu home services)
  #:use-module (gnu packages bash)
  #:use-module (guix build-system trivial)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (nongnu packages game-client)
  #:export (steam-home-services))

(define steam-spread
  (package
    (inherit steam)
    (name "steam-spread")
    (source #f)
    (build-system trivial-build-system)
    (arguments
     (list
      #:modules '((guix build utils))
      #:builder
      #~(begin
          (use-modules (guix build utils))
          (let* ((bash #$(this-package-input "bash-minimal"))
                 (base #$(this-package-input "steam"))
                 (exe (string-append #$output "/bin/steam")))
            (mkdir-p (dirname exe))
            (call-with-output-file exe
              (lambda (port)
                (format port
                        "#!~a/bin/sh~%export STEAM_FORCE_CLIENT=steamrt64~%exec ~a/bin/steam \"$@\"~%"
                        bash base)))
            (chmod exe #o555)
            (when (file-exists? (string-append base "/share"))
              (copy-recursively (string-append base "/share")
                                (string-append #$output "/share")))))))
    (native-inputs '())
    (inputs
     (list bash-minimal
           steam))))

(define (steam-home-services)
  (list
   (simple-service 'spread-steam-package
                   home-profile-service-type
                   (list steam-spread))))
