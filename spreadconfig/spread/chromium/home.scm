;;; Chromium Guix Home layer (ungoogled-chromium with Wayland and basic
;;; password store to avoid GPG keyring prompts on startup).

(define-module (spread chromium home)
  #:use-module (gnu home services)
  #:use-module (gnu packages base)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages chromium)
  #:use-module (guix build-system trivial)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (spread desktop home)
  #:export (chromium-home-services))

(define ungoogled-chromium-spread
  (package
    (inherit ungoogled-chromium)
    (name "ungoogled-chromium-spread")
    (source #f)
    (build-system trivial-build-system)
    (arguments
     (list
      #:modules '((guix build utils))
      #:builder
      #~(begin
          (use-modules (guix build utils))
          (let* ((bash #$(this-package-input "bash-minimal"))
                 (chromium #$(this-package-input "ungoogled-chromium"))
                 (locales #$(this-package-input "glibc-utf8-locales"))
                 (exe (string-append #$output "/bin/chromium")))
            (setenv "GUIX_LOCPATH" (string-append locales "/lib/locale"))
            (setlocale LC_ALL "en_US.utf8")
            (mkdir-p (dirname exe))
            (symlink (string-append chromium "/bin/chromedriver")
                     (string-append #$output "/bin/chromedriver"))
            (call-with-output-file exe
              (lambda (port)
                (format port
                        "#!~a/bin/sh~%exec ~a/bin/chromium --ozone-platform=wayland --password-store=basic \"$@\"~%"
                        bash chromium)))
            (chmod exe #o555)
            (copy-recursively (string-append chromium "/share")
                              (string-append #$output "/share"))
            (substitute* (string-append #$output "/share/applications/chromium.desktop")
              ((chromium) #$output))))))
    (native-inputs '())
    (inputs
     (list bash-minimal
           glibc-utf8-locales
           ungoogled-chromium))))

(define (chromium-home-services)
  (list
   (simple-service 'spread-chromium-package
                   home-profile-service-type
                   (list ungoogled-chromium-spread))
   (simple-service 'spread-chromium-mimeapps
                   home-mimeapps-service-type
                   '(("x-scheme-handler/chromium" . "chromium.desktop")))))
