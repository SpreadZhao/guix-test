;;; Waydroid Guix Home layer (Android APK and market URI MIME handlers).

(define-module (spread waydroid home)
  #:use-module (gnu home services)
  #:use-module (spread desktop home)
  #:export (waydroid-home-services))

(define (waydroid-home-services)
  (list
   (simple-service 'spread-waydroid-mimeapps
                   home-mimeapps-service-type
                   '(("application/vnd.android.package-archive" . "waydroid.app.install.desktop")
                     ("x-scheme-handler/market" . "waydroid.market.desktop")))))
