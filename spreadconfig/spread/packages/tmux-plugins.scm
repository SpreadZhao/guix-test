;;; Self-maintained tmux plugins matching nixpkgs revisions.

(define-module (spread packages tmux-plugins)
  #:use-module (gnu packages bash)
  #:use-module (guix build-system copy)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module (guix git-download)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (tmux-plugin-vim-tmux-navigator
            tmux-plugin-tmux-fzf
            tmux-plugin-prefix-highlight))

(define-public tmux-plugin-vim-tmux-navigator
  (let ((commit "c45243dc1f32ac6bcf6068e5300f3b2b237e576a")
        (revision "0"))
    (package
      (name "tmux-plugin-vim-tmux-navigator")
      (version (git-version "1.0" revision commit))
      (source
       (origin
         (method url-fetch)
         (uri (string-append
               "https://github.com/christoomey/vim-tmux-navigator/archive/"
               commit ".tar.gz"))
         (file-name (string-append name "-" version ".tar.gz"))
         (sha256
          (base32 "0g6nabkg3nhabic8xvdgil89v3v0zkkz49q1h6ccv2g3p781hdvc"))))
      (build-system copy-build-system)
      (inputs (list bash-minimal))
      (arguments
       (list
        #:install-plan
        #~'(("vim-tmux-navigator.tmux"
             "share/tmux-plugins/vim-tmux-navigator/"))))
      (home-page "https://github.com/christoomey/vim-tmux-navigator")
      (synopsis "Navigate between tmux panes and Vim splits")
      (description
       "Tmux plugin companion for vim-tmux-navigator that forwards pane
navigation keys to Vim or Neovim when active and switches tmux panes
otherwise.")
      (license license:expat))))

(define-public tmux-plugin-tmux-fzf
  (let ((commit "05af76daa2487575b93a4f604693b00969f19c2f")
        (revision "0"))
    (package
      (name "tmux-plugin-tmux-fzf")
      (version (git-version "0.0.0" revision commit))
      (source
       (origin
         (method url-fetch)
         (uri (string-append
               "https://github.com/sainnhe/tmux-fzf/archive/"
               commit ".tar.gz"))
         (file-name (string-append name "-" version ".tar.gz"))
         (sha256
          (base32 "1rk45pw2lrg4px2xkkcmb5a5ymgmfsmayjvvkf1qd420d7rfgl07"))))
      (build-system copy-build-system)
      (inputs (list bash-minimal))
      (arguments
       (list
        #:install-plan
        #~'(("main.tmux" "share/tmux-plugins/tmux-fzf/")
            ("main.sh" "share/tmux-plugins/tmux-fzf/")
            ("scripts" "share/tmux-plugins/tmux-fzf/scripts"))))
      (home-page "https://github.com/sainnhe/tmux-fzf")
      (synopsis "Manage tmux sessions, windows, panes, and commands with fzf")
      (description
       "Tmux plugin that provides an interactive fzf menu for managing
sessions, windows, panes, commands, keybindings, clipboard, and processes.")
      (license license:expat))))

(define-public tmux-plugin-prefix-highlight
  (let ((commit "15acc6172300bc2eb13c81718dc53da6ae69de4f")
        (revision "0"))
    (package
      (name "tmux-plugin-prefix-highlight")
      (version (git-version "0.0.0" revision commit))
      (source
       (origin
         (method url-fetch)
         (uri (string-append
               "https://github.com/tmux-plugins/tmux-prefix-highlight/archive/"
               commit ".tar.gz"))
         (file-name (string-append name "-" version ".tar.gz"))
         (sha256
          (base32 "02darbhw3jlwlshybknabwyr4iv08afgfba0lq6jvvgnkc1rgnr4"))))
      (build-system copy-build-system)
      (inputs (list bash-minimal))
      (arguments
       (list
        #:install-plan
        #~'(("prefix_highlight.tmux"
             "share/tmux-plugins/prefix-highlight/"))))
      (home-page "https://github.com/tmux-plugins/tmux-prefix-highlight")
      (synopsis "Highlight when the tmux prefix key is pressed")
      (description
       "Tmux plugin that displays an indicator in the status line when the
tmux prefix key, copy mode, or synchronize-panes mode is active.")
      (license license:expat))))
