;;; TextBridge Wi-Fi desktop server and ADB reverse helper.

(define-module (spread textbridge home)
  #:use-module (gnu home services)
  #:use-module (gnu home services shepherd)
  #:use-module (guix gexp)
  #:use-module (spread packages textbridge)
  #:export (textbridge-home-services))

(define (json-string value)
  (string-append
   "\""
   (string-concatenate
    (map (lambda (ch)
           (case ch
             ((#\\) "\\\\")
             ((#\") "\\\"")
             ((#\newline) "\\n")
             ((#\return) "\\r")
             ((#\tab) "\\t")
             (else (string ch))))
         (string->list value)))
   "\""))

(define (textbridge-server-config host-slug)
  (plain-file
   "textbridge-server.json"
   (string-append
    "{\"device_name\":" (json-string host-slug)
    ",\"discovery_enabled\":true"
    ",\"discovery_port\":17322"
    ",\"listen_host\":\"0.0.0.0\""
    ",\"listen_port\":17321"
    ",\"max_text_bytes\":16384"
    ",\"request_timeout_ms\":2000}\n")))

(define* (textbridge-home-services #:key (host-slug "vm"))
  (let ((config-file (textbridge-server-config host-slug)))
    (list
     (simple-service 'spread-textbridge-packages
                     home-profile-service-type
                     (list textbridge-server
                           textbridge-adb-connect))
     (simple-service 'spread-textbridge-shepherd
                     home-shepherd-service-type
                     (list
                      (shepherd-service
                        (provision '(textbridge-server))
                        (auto-start? #t)
                        (respawn? #t)
                        (respawn-delay 2)
                        (modules '((shepherd support) (srfi srfi-1)))
                        (documentation
                         "Run the TextBridge Wi-Fi HTTP server for Fcitx5.")
                        (start
                         #~(lambda _
                             (let* ((runtime-dir
                                     (or (let ((v (getenv "XDG_RUNTIME_DIR")))
                                           (and v (not (string-null? v)) v))
                                         (string-append "/run/user/"
                                                        (number->string (getuid)))))
                                    (env (cons* (string-append "XDG_RUNTIME_DIR=" runtime-dir)
                                                "PYTHONDONTWRITEBYTECODE=1"
                                                (remove (lambda (entry)
                                                          (or (string-prefix? "XDG_RUNTIME_DIR=" entry)
                                                              (string-prefix? "PYTHONDONTWRITEBYTECODE=" entry)))
                                                        (environ)))))
                               ((make-forkexec-constructor
                                 (list #$(file-append textbridge-server
                                                      "/bin/textbridge-server")
                                       "--config"
                                       #$config-file)
                                 #:environment-variables env
                                 #:log-file
                                 (string-append %user-log-dir
                                                "/textbridge-server.log"))))))
                        (stop #~(make-kill-destructor))))))))
