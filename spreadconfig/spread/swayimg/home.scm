;;; swayimg image viewer Guix Home layer (Lua config + image MIME defaults).

(define-module (spread swayimg home)
  #:use-module (gnu home services)
  #:use-module (gnu packages image-viewers)
  #:use-module (gnu services)
  #:use-module (spread desktop home)
  #:use-module (spread files)
  #:export (swayimg-home-services))

(define %swayimg-mime-types
  '("image/avif"
    "image/bmp"
    "image/gif"
    "image/heic"
    "image/heif"
    "image/jpeg"
    "image/jpg"
    "image/jxl"
    "image/pbm"
    "image/pjpeg"
    "image/png"
    "image/svg+xml"
    "image/tiff"
    "image/webp"
    "image/x-bmp"
    "image/x-exr"
    "image/x-pcx"
    "image/x-png"
    "image/x-portable-anymap"
    "image/x-portable-bitmap"
    "image/x-portable-graymap"
    "image/x-portable-pixmap"
    "image/x-targa"
    "image/x-tga"
    "image/x-xbitmap"))

(define (swayimg-home-services)
  (list
   (simple-service 'spread-swayimg-package
                   home-profile-service-type
                   (list swayimg))
   (simple-service 'spread-swayimg-config
                   home-xdg-configuration-files-service-type
                   `(("swayimg" ,(repo-link "spread/swayimg/config"))))
   (simple-service 'spread-swayimg-mime
                   home-mimeapps-service-type
                   (map (lambda (mime) (cons mime "swayimg.desktop"))
                        %swayimg-mime-types))))
