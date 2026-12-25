;;; File management helpers for spreadconfig on Guix.
;;;
;;; Explicit boundary between mutable symlinks and immutable store files:
;;;   1. `repo-link' (out-of-store symlink, live reload without reconfigure):
;;;      Pure user dotfiles and standalone scripts that do not interpolate
;;;      `/gnu/store' paths, theme tokens, or host-specific variables
;;;      (e.g. spread/git/config, spread/zsh/custom.zsh, future nvim/*.lua).
;;;   2. `template-file' (immutable UTF-8 store file rendered from a local template):
;;;      Real text config files that need single-pass `@KEY@' substitution for
;;;      `(spread theme)' colors, `/gnu/store' paths, or host parameters
;;;      (e.g. spread/starship/starship.toml, spread/tmux/tmux.conf, spread/zsh/init.zsh).
;;;      - Single-pass replacement prevents double expansion.
;;;      - Not for binary files.
;;;      - Values are inserted literally: colors and `/gnu/store' paths are safe
;;;        as-is; wrap arbitrary strings with `shell-quote' or `toml-string'
;;;        (and prefer a structured serializer such as `(json)' for JSON files).
;;;   3. `local-file' (immutable store copy):
;;;      System-level / early-boot / privileged assets under `/etc' or Shepherd
;;;      (e.g. SSH authorized keys, udev rules, PAM configs) that must never
;;;      depend on a mutable file under `$HOME'.

(define-module (spread files)
  #:use-module (guix gexp)
  #:use-module (ice-9 match)
  #:use-module (ice-9 regex)
  #:use-module (ice-9 string-fun)
  #:export (%repo-runtime-dir
            %repo-source-dir
            shell-quote
            toml-string
            repo-link
            template-file))

(define %repo-runtime-dir
  "/home/spreadzhao/workspaces/spreadconfig")

(define %repo-source-dir
  (let ((self (search-path %load-path "spread/files.scm")))
    (if self
        (dirname (dirname self))
        %repo-runtime-dir)))

(define %placeholder-rx
  (make-regexp "^@[A-Za-z0-9_]+@$"))

(define (valid-relative-path? path)
  (and (string? path)
       (not (string-null? path))
       (not (string-prefix? "/" path))
       (not (string-contains path ".."))))

(define (checked-source-path relative)
  (unless (valid-relative-path? relative)
    (error "spread/files: invalid repository-relative path" relative))
  (let ((full (string-append %repo-source-dir "/" relative)))
    (unless (file-exists? full)
      (error "spread/files: missing repository asset" relative full))
    full))

(define (path->store-name prefix relative)
  (string-append
   prefix "-"
   (string-map (lambda (c)
                 (if (or (char-alphabetic? c)
                         (char-numeric? c)
                         (memv c '(#\. #\_ #\-)))
                     c
                     #\-))
               relative)))

(define (shell-quote str)
  "Return STR quoted as a single POSIX shell word."
  (string-append "'" (string-replace-substring str "'" "'\\''") "'"))

(define (toml-string str)
  "Return STR escaped and quoted as a TOML / JSON basic string."
  (call-with-output-string
   (lambda (port)
     (display #\" port)
     (string-for-each
      (lambda (ch)
        (let ((code (char->integer ch)))
          (cond
           ((char=? ch #\\) (display "\\\\" port))
           ((char=? ch #\") (display "\\\"" port))
           ((char=? ch #\newline) (display "\\n" port))
           ((char=? ch #\return) (display "\\r" port))
           ((char=? ch #\tab) (display "\\t" port))
           ((char=? ch #\backspace) (display "\\b" port))
           ((char=? ch #\page) (display "\\f" port))
           ((or (< code #x20) (= code #x7f))
            (format port "\\u~4,'0x" code))
           (else (display ch port)))))
      str)
     (display #\" port))))

(define* (repo-link relative #:key (repo-dir %repo-runtime-dir))
  "Return a store symlink pointing outside `/gnu/store' to RELATIVE inside
REPO-DIR.  Used with `home-xdg-configuration-files-service-type' or
`home-files-service-type' so edits take effect immediately without reconfigure."
  (checked-source-path relative)
  (computed-file
   (path->store-name "repo-link" relative)
   #~(symlink #$(string-append repo-dir "/" relative)
              #$output)))

(define* (template-file name relative replacements
                        #:key (allow-unused? #f))
  "Render UTF-8 repository file RELATIVE into an immutable `/gnu/store' file
named NAME via single-pass `@KEY@' substitution.  Each entry in REPLACEMENTS
must be `(key . value)' where KEY matches `@[A-Za-z0-9_]+@' and VALUE is a
string or a file-like object such as `file-append'.  Fails the build if a
required placeholder is missing (unless ALLOW-UNUSED? is #t) or if any
`@theme_*@' token remains unresolved."
  (for-each
   (match-lambda
     ((key . _)
      (unless (and (string? key) (regexp-exec %placeholder-rx key))
        (error "template-file: placeholder must match @NAME@" key relative))))
   replacements)
  (let* ((source (local-file (checked-source-path relative)
                             (path->store-name "template-src" relative)))
         (pair-gexps (map (match-lambda
                            ((key . value)
                             #~(cons #$key #$value)))
                          replacements)))
    (computed-file
     name
     #~(begin
         (use-modules (ice-9 match)
                      (ice-9 regex)
                      (ice-9 textual-ports))
         (let* ((input (call-with-input-file #$source get-string-all))
                (pairs (list #$@pair-gexps))
                (seen (make-hash-table))
                (rendered
                 (regexp-substitute/global
                  #f "@[A-Za-z0-9_]+@" input
                  'pre
                  (lambda (m)
                    (let* ((token (match:substring m))
                           (entry (assoc token pairs)))
                      (cond
                       (entry
                        (hash-set! seen token #t)
                        (cdr entry))
                       ((string-prefix? "@theme_" token)
                        (error "template-file: unresolved theme placeholder"
                               token #$relative))
                       (else token))))
                  'post)))
           (unless #$allow-unused?
             (for-each
              (match-lambda
                ((key . _)
                 (unless (hash-ref seen key)
                   (error "template-file: placeholder not found in template"
                          key #$relative))))
              pairs))
           (call-with-output-file #$output
             (lambda (port)
               (put-string port rendered))))))))
