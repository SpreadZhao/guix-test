;;; Personal Guix package: codex (official static musl Linux x86_64 release).
;;; Installed in the independent agents Guix profile rather than Home.

(define-module (spread packages codex)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages compression)
  #:use-module (gnu packages virtualization)
  #:use-module (guix build-system copy)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (codex))

(define-public codex
  (package
    (name "codex")
    (version "0.180.0")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/openai/codex/releases/download/rust-v"
             version "/codex-package-x86_64-unknown-linux-musl.tar.zst"))
       (sha256
        (base32 "189806gz1qqqxphz3b4x71hia17vzpihd6azf34pgx9n1ay7mjfw"))))
    (build-system copy-build-system)
    (arguments
     (list
      #:install-plan
      #~'(("." "lib/codex"))
      #:phases
      #~(modify-phases %standard-phases
          (replace 'unpack
            (lambda* (#:key source #:allow-other-keys)
              (invoke "tar" "--zstd" "-xf" source)))
          (add-after 'install 'wrap-and-completions
            (lambda* (#:key inputs outputs #:allow-other-keys)
              (let* ((out (assoc-ref outputs "out"))
                     (bin (string-append out "/bin"))
                     (lib-bin (string-append out "/lib/codex/bin"))
                     (codex-bin (string-append lib-bin "/codex"))
                     (bash (search-input-file inputs "/bin/bash"))
                     (bwrap-bin (dirname (search-input-file inputs "/bin/bwrap")))
                     (zsh-dir (string-append out "/share/zsh/site-functions"))
                     (bash-dir (string-append out "/share/bash-completion/completions")))
                (mkdir-p bin)
                (symlink "../lib/codex/bin/codex-code-mode-host"
                         (string-append bin "/codex-code-mode-host"))
                (call-with-output-file (string-append bin "/codex")
                  (lambda (port)
                    (format port "#!~a~%" bash)
                    (display "export CODEX_EXECUTABLE_PATH=\"${CODEX_EXECUTABLE_PATH:-$HOME/.local/bin/codex}\"\n" port)
                    (display "export DISABLE_AUTOUPDATER=1\n" port)
                    (format port "export PATH=\"~a${PATH:+:$PATH}\"~%" bwrap-bin)
                    (format port "exec ~s \"$@\"~%" codex-bin)))
                (chmod (string-append bin "/codex") #o555)
                (mkdir-p zsh-dir)
                (mkdir-p bash-dir)
                (let ((gen (lambda (shell dest)
                             (let* ((in+out (pipe))
                                    (pid (spawn codex-bin
                                                (list codex-bin "completion" shell)
                                                #:output (cdr in+out))))
                               (close-port (cdr in+out))
                               (call-with-output-file dest
                                 (lambda (out-port)
                                   (dump-port (car in+out) out-port)))
                               (close-port (car in+out))
                               (unless (zero? (status:exit-val (cdr (waitpid pid))))
                                 (error "codex completion failed" shell))))))
                  (gen "zsh" (string-append zsh-dir "/_codex"))
                  (gen "bash" (string-append bash-dir "/codex"))))))
          ;; Upstream musl binaries are already statically linked and stripped.
          (delete 'strip)
          (delete 'validate-runpath))))
    (native-inputs (list zstd))
    (inputs (list bash-minimal bubblewrap))
    (supported-systems '("x86_64-linux"))
    (home-page "https://github.com/openai/codex")
    (synopsis "OpenAI Codex CLI (upstream static binary release)")
    (description
     "This package provides the OpenAI Codex terminal coding agent from the
official static Linux x86_64 release archive, including its manifest and
shell completions.")
    (license license:asl2.0)))
