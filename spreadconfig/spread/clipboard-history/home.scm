;;; Wayland clipboard history (`cliphist' + text/image watcher Shepherd services).

(define-module (spread clipboard-history home)
  #:use-module (gnu home services)
  #:use-module (gnu home services shepherd)
  #:use-module (gnu packages xdisorg)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:export (clipboard-history-home-services))

(define (cliphist-watcher-service name mime-type)
  (shepherd-service
    (provision (list name))
    (requirement '(sway-session))
    (auto-start? #f)
    (respawn? #f)
    (modules '((shepherd support)))
    (documentation
     (string-append "Watch Wayland " mime-type " clipboard entries into cliphist."))
    (start
     #~(lambda _
         ((make-forkexec-constructor
           (list #$(file-append wl-clipboard "/bin/wl-paste")
                 "--type" #$mime-type
                 "--watch"
                 #$(file-append cliphist "/bin/cliphist")
                 "store"
                 "-max-items" "1000")
           #:environment-variables (environ)
           #:log-file
           (string-append %user-log-dir "/" #$(symbol->string name) ".log")))))
    (stop #~(make-kill-destructor))))

(define (clipboard-history-home-services)
  (list
   (simple-service 'spread-cliphist-package
                   home-profile-service-type
                   (list cliphist))
   (simple-service 'spread-cliphist-shepherd
                   home-shepherd-service-type
                   (list (cliphist-watcher-service 'cliphist-text "text")
                         (cliphist-watcher-service 'cliphist-image "image")))))
