;;; CLI agents Guix Home layer (two-tier profiles + seed-once configs).
;;;   - Layer 1 (Guix profile): `$SPREADCONFIG_AGENTS_PROFILE' holds `codex',
;;;     `claude-code', and `antigravity-cli' and upgrades independently via
;;;     `sgs agents switch' without touching the main system generation.
;;;   - Layer 2 (account profiles): `codex-<profile>' and `agy-<profile>'
;;;     wrappers isolate runtime data per account while keeping bare `codex'
;;;     and `agy' off PATH; `claude' runs bare without seeded config.
;;;   - On-demand user Shepherd services `antigravity-remote-control-<profile>'
;;;     are started by `agy-<profile>' for interactive CLI sessions once OAuth
;;;     credentials exist.
;;;   - Seed-once activation copies default `config.toml' and `settings.json'
;;;     into each account profile when missing or a symlink, so later runtime
;;;     edits stay intact.

(define-module (spread agents home)
  #:use-module (gnu home services)
  #:use-module (gnu home services shells)
  #:use-module (gnu home services shepherd)
  #:use-module (gnu packages admin)
  #:use-module (gnu packages base)
  #:use-module (gnu packages bash)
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

(define (agy-remote-control-service-name profile)
  (string-append "antigravity-remote-control-" profile))

(define (agy-wrapper profile)
  ;; auth.NewCLITokenStorage defaults to Secret Service (D-Bus) on Linux;
  ;; WSL_INTEROP=1 switches it to file-based token storage inside --gemini_dir.
  ;; Interactive sessions start the profile's remote-control Shepherd service on
  ;; demand once an OAuth token exists.
  (let ((service-name (agy-remote-control-service-name profile)))
    (computed-file
     (string-append "agy-" profile)
     #~(begin
         (call-with-output-file #$output
           (lambda (port)
             (format port "#!~a~%" #$(file-append bash-minimal "/bin/bash"))
             (display "set -euo pipefail\n" port)
             (display #$(string-append
                         "profile=\"" %default-agents-profile-expr "\"\n"
                         "bin=\"$profile/bin/agy\"\n"
                         "if [[ ! -x \"$bin\" ]]; then\n"
                         "  echo \"error: $bin not found; run 'sgs agents switch' first\" >&2\n"
                         "  exit 127\n"
                         "fi\n"
                         "data_home=\"${XDG_DATA_HOME:-$HOME/.local/share}\"\n"
                         "umask 077\n"
                         "export WSL_INTEROP=1\n"
                         "export ANTIGRAVITY_GEMINI_DIR=\"$data_home/antigravity/profiles/" profile "\"\n"
                         "mkdir -p -- \"$ANTIGRAVITY_GEMINI_DIR\"\n"
                         "agy=(\"$bin\" --gemini_dir=\"$ANTIGRAVITY_GEMINI_DIR\")\n"
                         "\n"
                         "needs_server() {\n"
                         "  local session=false\n"
                         "  while (( $# )); do\n"
                         "    case \"$1\" in\n"
                         "      -h|--help|--version|--no-server|--server|--remote-agent) return 1 ;;\n"
                         "      --add-dir|--agent|--conversation|--effort|--hub-port|--input-format|--json-schema|--log-file|--mode|--model|--output-format|--print-timeout|--print|--project|--prompt|--prompt-interactive|--resume|--settings|-i|-p|-r)\n"
                         "        (( $# > 1 )) || return 1\n"
                         "        shift ;;\n"
                         "      --) break ;;\n"
                         "      agentview|acp) session=true ;;\n"
                         "      -*) ;;\n"
                         "      *) [[ $session == true ]] || return 1 ;;\n"
                         "    esac\n"
                         "    shift\n"
                         "  done\n"
                         "}\n"
                         "\n"
                         "if [[ -f \"$ANTIGRAVITY_GEMINI_DIR/antigravity-cli/antigravity-oauth-token\" ]] && needs_server \"$@\"; then\n"
                         "  service=\"" service-name "\"\n")
                      port)
             (format port "  ~a enable \"$service\" >/dev/null 2>&1 || true~%"
                     #$(file-append shepherd-1.0 "/bin/herd"))
             (format port "  ~a start \"$service\" >/dev/null~%"
                     #$(file-append shepherd-1.0 "/bin/herd"))
             (display "  for ((attempt = 0; attempt < 60; attempt++)); do\n" port)
             (display "    status=$(\"${agy[@]}\" server status 2>/dev/null || true)\n" port)
             (display "    if [[ $status == *\"Status: running\"* && $status == *\"Mode: remote-control\"* ]]; then\n" port)
             (display "      exec \"${agy[@]}\" --server \"$@\"\n" port)
             (display "    fi\n" port)
             (format port "    ~a 0.25~%" #$(file-append coreutils "/bin/sleep"))
             (display "  done\n" port)
             (display "  echo \"Remote Control did not start. Check herd status $service\" >&2\n" port)
             (display "  exit 1\n" port)
             (display "fi\n" port)
             (display "exec \"${agy[@]}\" \"$@\"\n" port)))
         (chmod #$output #o555)))))

(define (agy-remote-control-service profile wrapper)
  (let ((service-name (agy-remote-control-service-name profile)))
    (shepherd-service
      (provision (list (string->symbol service-name)))
      (auto-start? #f)
      (respawn? #t)
      (respawn-delay 10)
      (modules '((shepherd support)))
      (documentation
       (string-append "Antigravity remote-control daemon (" profile ")."))
      (start
       #~(lambda _
           (let* ((non-empty-env
                   (lambda (name)
                     (let ((val (getenv name)))
                       (and val (not (string-null? val)) val))))
                  (home (or (non-empty-env "HOME")
                            (passwd:dir (getpwuid (getuid)))))
                  (data-home (or (non-empty-env "XDG_DATA_HOME")
                                 (string-append home "/.local/share")))
                  (state-home (or (non-empty-env "XDG_STATE_HOME")
                                  (string-append home "/.local/state")))
                  (agents-profile (or (non-empty-env "SPREADCONFIG_AGENTS_PROFILE")
                                      (string-append state-home
                                                     "/spreadconfig/profiles/agents")))
                  (agy-bin (string-append agents-profile "/bin/agy"))
                  (token (string-append data-home "/antigravity/profiles/"
                                        #$profile
                                        "/antigravity-cli/antigravity-oauth-token")))
             (and (access? agy-bin X_OK)
                  (file-exists? token)
                  ((make-forkexec-constructor
                    (list #$wrapper "remote-control" "serve")
                    #:environment-variables (environ)
                    #:log-file
                    (string-append %user-log-dir "/" #$service-name ".log")))))))
      (stop #~(make-kill-destructor)))))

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
  (let ((agy-wrappers
         (map (lambda (profile)
                (cons profile (agy-wrapper profile)))
              %agent-profiles)))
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
                       (map (lambda (entry)
                              `(,(string-append ".local/bin/agy-" (car entry))
                                ,(cdr entry)))
                            agy-wrappers))))
     (simple-service 'spread-agents-shepherd
                     home-shepherd-service-type
                     (map (lambda (entry)
                            (agy-remote-control-service (car entry) (cdr entry)))
                          agy-wrappers))
     (simple-service 'spread-agents-zsh-completions
                     home-zsh-service-type
                     (home-zsh-extension
                      (zshrc (list (codex-zsh-completions-file)))))
     (simple-service 'spread-agents-seed-configs
                     home-activation-service-type
                     (seed-agent-configs-gexp)))))
