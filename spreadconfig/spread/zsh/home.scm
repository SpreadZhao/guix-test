;;; Zsh feature — Guix Home layer:
;;;   - init.zsh   -> template-file (immutable `/gnu/store' plugin paths)
;;;   - custom.zsh -> repo-link (live-editable interactive settings)

(define-module (spread zsh home)
  #:use-module (gnu home services)
  #:use-module (gnu home services shells)
  #:use-module (gnu packages shells)
  #:use-module (gnu packages shellutils)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:use-module (spread files)
  #:export (zsh-home-services))

(define (zsh-init-file)
  (template-file
   "zshrc"
   "spread/zsh/init.zsh"
   `(("@zsh_completions@"
      . ,(file-append zsh-completions "/share/zsh/site-functions"))
     ("@zsh_fzf_tab@"
      . ,(file-append fzf-tab "/share/zsh/plugins/fzf-tab/fzf-tab.plugin.zsh"))
     ("@zsh_autosuggestions@"
      . ,(file-append zsh-autosuggestions
                      "/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh"))
     ("@zsh_syntax_highlighting@"
      . ,(file-append zsh-syntax-highlighting
                      "/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh")))))

(define (zsh-home-services)
  (list
   (simple-service 'spread-zsh-packages
                   home-profile-service-type
                   (list zsh-completions
                         fzf-tab
                         zsh-autosuggestions
                         zsh-syntax-highlighting))
   (simple-service 'spread-zsh-custom
                   home-xdg-configuration-files-service-type
                   `(("zsh/custom.zsh"
                      ,(repo-link "spread/zsh/custom.zsh"))))
   (service home-zsh-service-type
            (home-zsh-configuration
              (package zsh)
              (xdg-flavor? #t)
              (zshrc (list (zsh-init-file)))))))
