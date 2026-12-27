;;; Wayland clipboard tools (`wl-clipboard' + `copy-file' helper).

(define-module (spread wl-clipboard home)
  #:use-module (gnu home services)
  #:use-module (gnu packages xdisorg)
  #:use-module (gnu services)
  #:use-module (spread files)
  #:export (wl-clipboard-home-services))

(define (wl-clipboard-home-services)
  (list
   (simple-service 'spread-wl-clipboard-package
                   home-profile-service-type
                   (list wl-clipboard))
   (simple-service 'spread-wl-clipboard-scripts
                   home-files-service-type
                   `((".local/bin/copy-file"
                      ,(repo-link "spread/wl-clipboard/copy-file"))))))
