;;; Tmux Guix Home layer (plugins, scrollback, attach helper, and on-demand
;;; agent-notify Shepherd service).

(define-module (spread tmux home)
  #:use-module (gnu home services)
  #:use-module (gnu home services shepherd)
  #:use-module (gnu packages python)
  #:use-module (gnu packages tmux)
  #:use-module (guix gexp)
  #:use-module (spread files)
  #:use-module (spread packages tmux-plugins)
  #:use-module (spread theme)
  #:export (tmux-home-services))

(define %agent-notify-script
  (template-file
   "agent-notify.py"
   "spread/tmux/agent-notify.py"
   `(("@tmux@" . ,(file-append tmux "/bin/tmux"))
     ,@%theme-replacements)
   #:allow-unused? #t))

(define (tmux-home-services)
  (list
   (simple-service 'spread-tmux-package
                   home-profile-service-type
                   (list tmux))
   (simple-service 'spread-tmux-config
                   home-xdg-configuration-files-service-type
                   `(("tmux/tmux.conf"
                      ,(template-file
                        "tmux.conf"
                        "spread/tmux/tmux.conf"
                        `(("@scrollback_lua@"
                           . ,(string-append %repo-runtime-dir
                                             "/spread/tmux/scrollback.lua"))
                          ("@tmux_vim_tmux_navigator@"
                           . ,(file-append
                               tmux-plugin-vim-tmux-navigator
                               "/share/tmux-plugins/vim-tmux-navigator/vim-tmux-navigator.tmux"))
                          ("@tmux_fzf@"
                           . ,(file-append
                               tmux-plugin-tmux-fzf
                               "/share/tmux-plugins/tmux-fzf/main.tmux"))
                          ("@tmux_prefix_highlight@"
                           . ,(file-append
                               tmux-plugin-prefix-highlight
                               "/share/tmux-plugins/prefix-highlight/prefix_highlight.tmux"))
                          ,@%theme-replacements)
                        #:allow-unused? #t))
                     ("tmux/scrollback.lua"
                      ,(repo-link "spread/tmux/scrollback.lua"))))
   (simple-service 'spread-tmux-desktop
                   home-files-service-type
                   `((".local/share/applications/tmux_attach.desktop"
                      ,(plain-file
                        "tmux_attach.desktop"
                        (string-append
                         "[Desktop Entry]\n"
                         "Name=Tmux Attach\n"
                         "Comment=Attach to an unattached tmux session\n"
                         "Exec=" %repo-runtime-dir "/spread/tmux/tmux_attach.sh\n"
                         "Type=Application\n")))))
   (simple-service 'spread-tmux-shepherd
                   home-shepherd-service-type
                   (list
                    ;; On-demand service matching NixOS (no auto-start);
                    ;; start manually with `herd start agent-notify'.
                    (shepherd-service
                      (provision '(agent-notify))
                      (auto-start? #f)
                      (modules '((shepherd support)))
                      (documentation
                       "Show Codex and Antigravity notifications in tmux.")
                      (start
                       #~(lambda _
                           ((make-forkexec-constructor
                             (list #$(file-append python "/bin/python3")
                                   #$%agent-notify-script)
                             #:environment-variables (environ)
                             #:log-file
                             (string-append %user-log-dir
                                            "/agent-notify.log")))))
                      (stop #~(make-kill-destructor)))))))
