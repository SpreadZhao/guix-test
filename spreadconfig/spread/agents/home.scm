;;; CLI agents Guix Home layer (two-tier profiles + seed-once configs).
;;;   - Layer 1 (Guix profile): `$SPREADCONFIG_AGENTS_PROFILE' holds `codex',
;;;     `claude-code', and `antigravity-cli' and upgrades independently via
;;;     `sgs agents switch' without touching the main system generation.
;;;   - Layer 2 (account profiles): `codex-<profile>' and `agy-<profile>'
;;;     wrappers isolate runtime data per account while keeping bare `codex'
;;;     and `agy' off PATH; `claude' runs bare without seeded config.
;;;   - Seed-once activation copies default `config.toml' and `settings.json'
;;;     into each account profile when missing or a symlink, so later runtime
;;;     edits stay intact.

(define-module (spread agents home)
  #:use-module (gnu home services)
  #:use-module (gnu home services shells)
  #:use-module (gnu packages bash)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:export (%agent-profiles
            agents-home-services))

(define %agent-profiles
  '("spreadzhao" "supazodiac"))

(define %default-agents-profile-expr
  "${SPREADCONFIG_AGENTS_PROFILE:-${XDG_STATE_HOME:-$HOME/.local/state}/spreadconfig/profiles/agents}")

(define (shell-wrapper name body)
  "Build an executable store shell script named NAME with BODY."
  (computed-file
   name
   #~(begin
       (call-with-output-file #$output
         (lambda (port)
           (format port "#!~a~%" #$(file-append bash-minimal "/bin/sh"))
           (display "set -eu\n" port)
           (display #$body port)))
       (chmod #$output #o555))))

(define (claude-wrapper)
  (shell-wrapper
   "claude-wrapper"
   (string-append
    "profile=\"" %default-agents-profile-expr "\"\n"
    "bin=\"$profile/bin/claude\"\n"
    "if [ ! -x \"$bin\" ]; then\n"
    "  echo \"error: $bin not found; run 'sgs agents switch' first\" >&2\n"
    "  exit 127\n"
    "fi\n"
    "exec \"$bin\" \"$@\"\n")))

(define (codex-wrapper profile)
  (shell-wrapper
   (string-append "codex-" profile)
   (string-append
    "profile=\"" %default-agents-profile-expr "\"\n"
    "bin=\"$profile/bin/codex\"\n"
    "if [ ! -x \"$bin\" ]; then\n"
    "  echo \"error: $bin not found; run 'sgs agents switch' first\" >&2\n"
    "  exit 127\n"
    "fi\n"
    "data_home=\"${XDG_DATA_HOME:-$HOME/.local/share}\"\n"
    "umask 077\n"
    "export CODEX_HOME=\"$data_home/codex/profiles/" profile "\"\n"
    "export CODEX_CLI_PATH=\"$bin\"\n"
    "unset CODEX_SQLITE_HOME\n"
    "mkdir -p -- \"$CODEX_HOME\"\n"
    "exec \"$bin\" \"$@\"\n")))

(define (agy-wrapper profile)
  ;; auth.NewCLITokenStorage defaults to Secret Service (D-Bus) on Linux;
  ;; WSL_INTEROP=1 switches it to file-based token storage inside
  ;; --gemini_dir, and settings.json enables built-in sharedServer auto-start.
  (shell-wrapper
   (string-append "agy-" profile)
   (string-append
    "profile=\"" %default-agents-profile-expr "\"\n"
    "bin=\"$profile/bin/agy\"\n"
    "if [ ! -x \"$bin\" ]; then\n"
    "  echo \"error: $bin not found; run 'sgs agents switch' first\" >&2\n"
    "  exit 127\n"
    "fi\n"
    "data_home=\"${XDG_DATA_HOME:-$HOME/.local/share}\"\n"
    "umask 077\n"
    "export WSL_INTEROP=1\n"
    "export ANTIGRAVITY_GEMINI_DIR=\"$data_home/antigravity/profiles/" profile "\"\n"
    "mkdir -p -- \"$ANTIGRAVITY_GEMINI_DIR\"\n"
    "exec \"$bin\" --gemini_dir=\"$ANTIGRAVITY_GEMINI_DIR\" \"$@\"\n")))

(define (codex-zsh-completions-file)
  (plain-file
   "agents-completions.zsh"
   (string-append
    "if (( $+functions[compdef] )) && [[ -r \"" %default-agents-profile-expr "/share/zsh/site-functions/_codex\" ]]; then\n"
    "  autoload -Uz \"" %default-agents-profile-expr "/share/zsh/site-functions/_codex\"\n"
    "  compdef _codex "
    (string-join (map (lambda (p) (string-append "codex-" p)) %agent-profiles) " ")
    "\n"
    "fi\n")))

(define (seed-agent-configs-gexp)
  (let* ((codex-config (local-file "codex/config.toml" "codex-config.toml"))
         (agy-settings (local-file "antigravity/settings.json" "antigravity-settings.json"))
         (entries
          (append
           (map (lambda (profile)
                  #~(cons #$(string-append "codex/profiles/" profile "/config.toml")
                          #$codex-config))
                %agent-profiles)
           (map (lambda (profile)
                  #~(cons #$(string-append "antigravity/profiles/" profile
                                           "/antigravity-cli/settings.json")
                          #$agy-settings))
                %agent-profiles))))
    (with-imported-modules '((guix build utils))
      #~(let* ((mkdir-p (@ (guix build utils) mkdir-p))
               (non-empty-env (lambda (name)
                                (let ((val (getenv name)))
                                  (and val (not (string-null? val)) val))))
               (home (or (non-empty-env "HOME")
                         (passwd:dir (getpwuid (getuid)))))
               (data-home (or (non-empty-env "XDG_DATA_HOME")
                              (string-append home "/.local/share"))))
          (mkdir-p data-home)
          (for-each
           (lambda (entry)
             (let* ((rel (car entry))
                    (src (cdr entry))
                    (dest (string-append data-home "/" rel))
                    (st (false-if-exception (lstat dest))))
               ;; Seed only when missing or a symlink; never overwrite a
               ;; regular file modified by the agent at runtime.
               (when (or (not st) (eq? 'symlink (stat:type st)))
                 (let ((old-umask (umask #o077)))
                   (dynamic-wind
                     (const #t)
                     (lambda ()
                       (mkdir-p (dirname dest))
                       (when st
                         (delete-file dest))
                       (copy-file src dest)
                       (chmod dest #o600))
                     (lambda ()
                       (umask old-umask)))))))
           (list #$@entries))))))

(define (agents-home-services)
  (list
   (simple-service 'spread-agents-env-vars
                   home-environment-variables-service-type
                   '(("SPREADCONFIG_AGENTS_PROFILE"
                      . "${XDG_STATE_HOME:-$HOME/.local/state}/spreadconfig/profiles/agents")))
   (simple-service 'spread-agents-wrappers
                   home-files-service-type
                   (cons
                    `(".local/bin/claude" ,(claude-wrapper))
                    (append
                     (map (lambda (profile)
                            `(,(string-append ".local/bin/codex-" profile)
                              ,(codex-wrapper profile)))
                          %agent-profiles)
                     (map (lambda (profile)
                            `(,(string-append ".local/bin/agy-" profile)
                              ,(agy-wrapper profile)))
                          %agent-profiles))))
   (simple-service 'spread-agents-zsh-completions
                   home-zsh-service-type
                   (home-zsh-extension
                    (zshrc (list (codex-zsh-completions-file)))))
   (simple-service 'spread-agents-seed-configs
                   home-activation-service-type
                   (seed-agent-configs-gexp))))
