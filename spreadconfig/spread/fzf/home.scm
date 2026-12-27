;;; Fzf Guix Home layer (package, popup helper, and theme environment variables).

(define-module (spread fzf home)
  #:use-module (gnu home services)
  #:use-module (gnu packages terminals)
  #:use-module (gnu services)
  #:use-module (spread files)
  #:use-module (spread theme)
  #:export (fzf-home-services))

(define %fzf-color-opt
  (string-append
   "--color="
   (string-join
    (list (string-append "bg:" theme-background)
          (string-append "bg+:" theme-bright-background)
          (string-append "fg:" theme-white)
          (string-append "fg+:" theme-white)
          (string-append "hl:" theme-blue)
          (string-append "hl+:" theme-blue)
          (string-append "prompt:" theme-purple)
          (string-append "pointer:" theme-cyan)
          (string-append "marker:" theme-yellow)
          (string-append "header:" theme-purple)
          (string-append "info:" theme-green)
          (string-append "spinner:" theme-cyan)
          (string-append "selected-bg:" theme-bright-background)
          (string-append "border:" theme-bright-dark)
          (string-append "label:" theme-white))
    ",")))

(define (fzf-home-services)
  (list
   (simple-service 'spread-fzf-package
                   home-profile-service-type
                   (list fzf))
   (simple-service 'spread-fzf-scripts
                   home-files-service-type
                   `((".local/bin/fzf-popup"
                      ,(repo-link "spread/fzf/fzf-popup"))))
   (simple-service 'spread-fzf-env
                   home-environment-variables-service-type
                   `(("FZF_DEFAULT_COMMAND"      . "fd --type f")
                     ("FZF_DEFAULT_OPTS"         . ,%fzf-color-opt)
                     ("FZF_CTRL_T_COMMAND"       . "fd --type f")
                     ("FZF_CTRL_T_OPTS"          . "--preview 'spread-preview-file {}'")
                     ("FZF_ALT_C_COMMAND"        . "fd --type d")
                     ("FZF_ALT_C_OPTS"           . "--preview 'spread-preview-file {}'")
                     ("FZF_CTRL_R_OPTS"          . "--sort --exact")
                     ("FZF_COMPLETION_OPTS"      . "--border --info=inline")
                     ("FZF_COMPLETION_PATH_OPTS" . "--walker file,dir,follow,hidden")
                     ("FZF_COMPLETION_DIR_OPTS"  . "--walker dir,follow")))))
