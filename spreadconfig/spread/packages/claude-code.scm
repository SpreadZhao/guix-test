;;; Personal Guix package: claude-code (official Linux x86_64 release binary).
;;; Installed in the independent agents Guix profile rather than Home.

(define-module (spread packages claude-code)
  #:use-module (gnu packages base)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages networking)
  #:use-module (gnu packages rust-apps)
  #:use-module (gnu packages virtualization)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (nonguix build-system binary)
  #:use-module ((nonguix licenses) #:prefix license:)
  #:export (claude-code))

(define-public claude-code
  (package
    (name "claude-code")
    (version "2.1.358")
    (source
     (origin
       (method url-fetch)
       (uri (list
             (string-append
              "https://downloads.claude.ai/claude-code-releases/"
              version "/linux-x64/claude")
             (string-append
              "https://storage.googleapis.com/"
              "claude-code-dist-86c565f3-f756-42ad-8dfa-d59b1c096819/"
              "claude-code-releases/" version "/linux-x64/claude")))
       (sha256
        (base32 "1m8p0r2fs27wxq6j9kghwii9jl4bw3flcsj6gmi3w1glpc3791ml"))))
    (build-system binary-build-system)
    (arguments
     (list
      #:patchelf-plan
      #~'((".claude-unwrapped" ("glibc")))
      #:install-plan
      #~'((".claude-unwrapped" "bin/"))
      #:phases
      #~(modify-phases %standard-phases
          (replace 'unpack
            (lambda* (#:key source #:allow-other-keys)
              (copy-file source ".claude-unwrapped")
              (chmod ".claude-unwrapped" #o755)))
          (add-after 'install 'wrap-claude
            (lambda* (#:key inputs outputs #:allow-other-keys)
              (let* ((out (assoc-ref outputs "out"))
                     (wrapper (string-append out "/bin/claude"))
                     (unwrapped (string-append out "/bin/.claude-unwrapped"))
                     (bash (search-input-file inputs "/bin/bash"))
                     (extra-path
                      (string-join
                       (map (lambda (bin)
                              (dirname (search-input-file inputs bin)))
                            '("/bin/ps" "/bin/rg" "/bin/bwrap" "/bin/socat"))
                       ":")))
                (call-with-output-file wrapper
                  (lambda (port)
                    (format port "#!~a~%" bash)
                    (display "export DISABLE_AUTOUPDATER=1\n" port)
                    (display "export DISABLE_INSTALLATION_CHECKS=1\n" port)
                    (display "export USE_BUILTIN_RIPGREP=0\n" port)
                    (format port "export PATH=\"~a${PATH:+:$PATH}\"~%" extra-path)
                    (format port "exec -a \"$0\" ~s \"$@\"~%" unwrapped)))
                (chmod wrapper #o555))))
          ;; Stripping corrupts the embedded Bun JavaScript payload.
          (delete 'strip))))
    (inputs (list bash-minimal bubblewrap glibc procps ripgrep socat))
    (supported-systems '("x86_64-linux"))
    (home-page "https://www.anthropic.com/claude-code")
    (synopsis "Anthropic Claude Code CLI (upstream binary release)")
    (description
     "This package provides Anthropic's Claude Code terminal coding agent from
the official Linux x86_64 release binary.")
    (license (license:nonfree "https://www.anthropic.com/legal/commercial-terms"))))
