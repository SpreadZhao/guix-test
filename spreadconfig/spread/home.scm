;;; Common Guix Home environment builder (attached to operating-system via
;;; guix-home-service-type).

(define-module (spread home)
  #:use-module (gnu home)
  #:use-module (gnu home services)
  #:use-module (gnu home services shepherd)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:use-module (spread agents home)
  #:use-module (spread bat home)
  #:use-module (spread btop home)
  #:use-module (spread cli home)
  #:use-module (spread desktop home)
  #:use-module (spread direnv home)
  #:use-module (spread fonts home)
  #:use-module (spread foot home)
  #:use-module (spread fuzzel home)
  #:use-module (spread fzf home)
  #:use-module (spread gh home)
  #:use-module (spread git home)
  #:use-module (spread gnupg home)
  #:use-module (spread lazygit home)
  #:use-module (spread lf home)
  #:use-module (spread neovim home)
  #:use-module (spread pass home)
  #:use-module (spread secrets home)
  #:use-module (spread starship home)
  #:use-module (spread sway home)
  #:use-module (spread tmux home)
  #:use-module (spread wl-clipboard home)
  #:use-module (spread zsh home)
  #:export (make-home))

(define* (make-home #:key (host-slug "vm") (proxy #f))
  (home-environment
    (services
     (append
      (list
       (simple-service 'spread-env-vars
                       home-environment-variables-service-type
                       `(("SPREADCONFIG_REPO" . "$HOME/workspaces/spreadconfig")
                         ("SPREADCONFIG_HOST" . ,host-slug)
                         ("PATH" . "$HOME/workspaces/spreadconfig/scripts/guix:$HOME/.local/bin:$PATH")
                         ,@(if proxy
                               `(("http_proxy"  . ,proxy)
                                 ("https_proxy" . ,proxy)
                                 ("HTTP_PROXY"  . ,proxy)
                                 ("HTTPS_PROXY" . ,proxy)
                                 ("no_proxy"    . "127.0.0.1,localhost,.localdomain"))
                               '())))
       ;; Upstream Guix home-shepherd redirects only fd 0 to /dev/null on
       ;; daemonize, leaving fd 1/2 attached to the first login shell and
       ;; hanging non-interactive SSH sessions until killed.
       (simple-service 'shepherd-detach-stdio
                       home-shepherd-service-type
                       (list (shepherd-service
                               (provision '(detach-stdio))
                               (documentation "Detach daemonized shepherd stdout/stderr from login shell.")
                               (one-shot? #t)
                               (start
                                #~(lambda _
                                    (let ((null (open-output-file "/dev/null")))
                                      (dup2 (fileno null) 1)
                                      (dup2 (fileno null) 2)
                                      (close-port null)
                                      #t)))))))
      (agents-home-services)
      (cli-home-services)
      (desktop-home-services)
      (fonts-home-services)
      (foot-home-services)
      (fuzzel-home-services)
      (bat-home-services)
      (btop-home-services)
      (direnv-home-services)
      (fzf-home-services)
      (gh-home-services)
      (gnupg-home-services)
      (lazygit-home-services)
      (lf-home-services)
      (neovim-home-services)
      (pass-home-services)
      (secrets-home-services)
      (sway-home-services)
      (wl-clipboard-home-services)
      (zsh-home-services)
      (starship-home-services)
      (tmux-home-services)
      (git-home-services)
      %base-home-services))))
