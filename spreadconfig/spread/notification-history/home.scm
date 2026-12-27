;;; Desktop notification history (SQLite store + D-Bus monitor Shepherd service).

(define-module (spread notification-history home)
  #:use-module (gnu home services)
  #:use-module (gnu home services shepherd)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages glib)
  #:use-module (gnu packages python)
  #:use-module (gnu packages python-xyz)
  #:use-module (gnu packages sqlite)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:use-module (guix profiles)
  #:use-module (spread files)
  #:export (notification-history-home-services))

;; Isolated Python + python-dbus + PyGObject wrapper scoped strictly to the
;; notification-history listener so Python stays off user PATH.
(define %listener-wrapper
  (let ((listener-profile
         (profile
          (name "notification-history-python")
          (content (packages->manifest
                    (list python python-dbus python-pygobject))))))
    (computed-file
     "notification-history-listener"
     #~(begin
         (call-with-output-file #$output
           (lambda (port)
             (format port "#!~a~%" #$(file-append bash-minimal "/bin/sh"))
             (display "set -eu\n" port)
             (format port "GUIX_PROFILE=~a~%" #$listener-profile)
             (display "set +u\n. \"$GUIX_PROFILE/etc/profile\"\nset -u\n" port)
             (format port "exec ~a/bin/python3 -B ~a/spread/notification-history/listener.py \"$@\"~%"
                     #$listener-profile
                     #$%repo-runtime-dir)))
         (chmod #$output #o555)))))

(define (notification-history-home-services)
  (list
   (simple-service 'spread-notification-history-package
                   home-profile-service-type
                   (list sqlite))
   (simple-service 'spread-notification-history-files
                   home-files-service-type
                   `((".local/bin/notification-history"
                      ,(repo-link "spread/notification-history/notification-history"))
                     (".local/libexec/notification-history-listener"
                      ,%listener-wrapper)))
   (simple-service 'spread-notification-history-shepherd
                   home-shepherd-service-type
                   (list
                    (shepherd-service
                      (provision '(notification-history))
                      (requirement '(dbus sway-session))
                      (auto-start? #f)
                      (respawn? #f)
                      (modules '((shepherd support)))
                      (documentation
                       "Save desktop notifications from D-Bus into SQLite.")
                      (start
                       #~(lambda _
                           ((make-forkexec-constructor
                             (list #$%listener-wrapper)
                             #:environment-variables
                             (cons "NOTIFICATION_HISTORY_MAX_ENTRIES=100"
                                   (environ))
                             #:log-file
                             (string-append %user-log-dir
                                            "/notification-history.log")))))
                      (stop #~(make-kill-destructor)))))))
