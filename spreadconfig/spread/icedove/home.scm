;;; Icedove (Thunderbird) Guix Home layer (Wayland-enabled with declarative
;;; email account preferences matching NixOS thunderbird.nix).

(define-module (spread icedove home)
  #:use-module (gnu home services)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages gnuzilla)
  #:use-module (guix build-system trivial)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (spread desktop home)
  #:export (icedove-home-services))

(define icedove-spread
  (package
    (inherit icedove)
    (name "icedove-spread")
    (source #f)
    (build-system trivial-build-system)
    (arguments
     (list
      #:modules '((guix build utils))
      #:builder
      #~(begin
          (use-modules (guix build utils))
          (let* ((bash #$(this-package-input "bash-minimal"))
                 (base #$(this-package-input "icedove"))
                 (exe (string-append #$output "/bin/icedove")))
            (mkdir-p (dirname exe))
            (call-with-output-file exe
              (lambda (port)
                (format port
                        "#!~a/bin/sh~%export MOZ_ENABLE_WAYLAND=1~%exec ~a/bin/icedove \"$@\"~%"
                        bash base)))
            (chmod exe #o555)
            (copy-recursively (string-append base "/share")
                              (string-append #$output "/share"))
            (substitute* (string-append #$output "/share/applications/icedove.desktop")
              ((base) #$output))))))
    (native-inputs '())
    (inputs
     (list bash-minimal
           icedove))))

;; Account preference generator matching Home Manager's Thunderbird schema.
(define %email-accounts
  ;; (id name address real-name imap-host imap-port imap-auth imap-ssl
  ;;  smtp-host smtp-port smtp-auth smtp-ssl primary? gmail?)
  ;; auth: 3 = plain, 10 = xoauth2; ssl: 2 = STARTTLS, 3 = SSL/TLS
  '(("outlook_spreadzhao" "Outlook SpreadZhao"
     "spreadzhao@outlook.com" "Spread Zhao"
     "outlook.office365.com" 993 10 3
     "smtp-mail.outlook.com" 587 10 2 #t #f)
    ("gmail_spreadzhao" "Gmail SpreadZhao"
     "spreadzhao@gmail.com" "Spread Zhao"
     "imap.gmail.com" 993 10 3
     "smtp.gmail.com" 465 10 3 #f #t)
    ("gmail_superzodiac" "Gmail SuperZodiac"
     "supazodiac@gmail.com" "Supa Zodiac"
     "imap.gmail.com" 993 10 3
     "smtp.gmail.com" 465 10 3 #f #t)
    ("163_spreadzhao" "163 SpreadZhao"
     "bvm17486607@163.com" "Spread Zhao"
     "imap.163.com" 993 3 3
     "smtp.163.com" 465 3 3 #f #f)))

(define (pref-line key val)
  (string-append "user_pref(\"" key "\", "
                 (cond
                   ((string? val) (string-append "\"" val "\""))
                   ((boolean? val) (if val "true" "false"))
                   (else (number->string val)))
                 ");\n"))

(define (account-prefs entry)
  (let* ((id (list-ref entry 0))
         (name (list-ref entry 1))
         (address (list-ref entry 2))
         (real-name (list-ref entry 3))
         (imap-host (list-ref entry 4))
         (imap-port (list-ref entry 5))
         (imap-auth (list-ref entry 6))
         (imap-ssl (list-ref entry 7))
         (smtp-host (list-ref entry 8))
         (smtp-port (list-ref entry 9))
         (smtp-auth (list-ref entry 10))
         (smtp-ssl (list-ref entry 11))
         (primary? (list-ref entry 12))
         (gmail? (list-ref entry 13))
         (acc (string-append "mail.account.account_" id "."))
         (ident (string-append "mail.identity.id_" id "."))
         (srv (string-append "mail.server.server_" id "."))
         (smtp (string-append "mail.smtpserver.smtp_" id ".")))
    (string-concatenate
     (append
      (list (pref-line (string-append acc "identities") (string-append "id_" id))
            (pref-line (string-append acc "server") (string-append "server_" id))
            (pref-line (string-append ident "fullName") real-name)
            (pref-line (string-append ident "htmlSigText") "")
            (pref-line (string-append ident "smtpServer") (string-append "smtp_" id))
            (pref-line (string-append ident "useremail") address)
            (pref-line (string-append ident "valid") #t)
            (pref-line (string-append srv "authMethod") imap-auth)
            (pref-line (string-append srv "directory-rel")
                       (string-append "[ProfD]ImapMail/" id))
            (pref-line (string-append srv "hostname") imap-host)
            (pref-line (string-append srv "login_at_startup") #t)
            (pref-line (string-append srv "name") name)
            (pref-line (string-append srv "port") imap-port)
            (pref-line (string-append srv "socketType") imap-ssl)
            (pref-line (string-append srv "type") "imap")
            (pref-line (string-append srv "userName") address)
            (pref-line (string-append smtp "authMethod") smtp-auth)
            (pref-line (string-append smtp "hostname") smtp-host)
            (pref-line (string-append smtp "port") smtp-port)
            (pref-line (string-append smtp "try_ssl") smtp-ssl)
            (pref-line (string-append smtp "username") address))
      (if gmail?
          (list (pref-line (string-append srv "is_gmail") #t))
          '())
      (if primary?
          (list (pref-line "mail.accountmanager.defaultaccount"
                           (string-append "account_" id))
                (pref-line "mail.smtp.defaultserver"
                           (string-append "smtp_" id)))
          '())))))

(define %icedove-user-js
  (let ((ids (map car %email-accounts)))
    (string-concatenate
     (append
      (list "// Generated by spreadconfig.\n\n"
            (pref-line "mail.accountmanager.accounts"
                       (string-join
                        (append (map (lambda (id) (string-append "account_" id)) ids)
                                '("account1"))
                        ","))
            (pref-line "mail.smtpservers"
                       (string-join
                        (map (lambda (id) (string-append "smtp_" id)) ids)
                        ","))
            (pref-line "mail.openpgp.allow_external_gnupg" #f))
      (map account-prefs %email-accounts)))))

(define %icedove-profiles-ini
  "[General]
StartWithLastProfile=1
Version=2

[Profile0]
Default=1
IsRelative=1
Name=default
Path=default
")

(define (icedove-home-services)
  (list
   (simple-service 'spread-icedove-package
                   home-profile-service-type
                   (list icedove-spread))
   (simple-service 'spread-icedove-profile
                   home-files-service-type
                   `((".thunderbird/profiles.ini"
                      ,(plain-file "icedove-profiles.ini" %icedove-profiles-ini))
                     (".thunderbird/default/user.js"
                      ,(plain-file "icedove-user.js" %icedove-user-js))))
   (simple-service 'spread-icedove-mimeapps
                   home-mimeapps-service-type
                   '(("message/rfc822" . "icedove.desktop")
                     ("x-scheme-handler/mailto" . "icedove.desktop")))))
