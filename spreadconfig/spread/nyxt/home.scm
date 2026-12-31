;;; Nyxt browser Guix Home layer (CEF AppImage, repo-linked config.lisp,
;;; generated theme palette.json, and default web browser MIME handlers).

(define-module (spread nyxt home)
  #:use-module (gnu home services)
  #:use-module (guix gexp)
  #:use-module (spread desktop home)
  #:use-module (spread files)
  #:use-module (spread packages nyxt)
  #:use-module (spread theme)
  #:export (nyxt-home-services))

(define %nyxt-palette-json
  (string-append
   "{\n"
   (string-join
    (map (lambda (pair)
           (string-append "  \"" (car pair) "\": \""
                          (strip-hash (cdr pair)) "\""))
         %theme-palette)
    ",\n")
   "\n}\n"))

(define (nyxt-home-services)
  (list
   (simple-service 'spread-nyxt-package
                   home-profile-service-type
                   (list nyxt-cef))
   (simple-service 'spread-nyxt-config
                   home-xdg-configuration-files-service-type
                   `(("nyxt/config.lisp"
                      ,(repo-link "spread/nyxt/config.lisp"))
                     ("nyxt/palette.json"
                      ,(plain-file "nyxt-palette.json" %nyxt-palette-json))))
   (simple-service 'spread-nyxt-mimeapps
                   home-mimeapps-service-type
                   '(("application/xhtml+xml" . "nyxt.desktop")
                     ("text/html" . "nyxt.desktop")
                     ("x-scheme-handler/about" . "nyxt.desktop")
                     ("x-scheme-handler/http" . "nyxt.desktop")
                     ("x-scheme-handler/https" . "nyxt.desktop")
                     ("x-scheme-handler/unknown" . "nyxt.desktop")))))
