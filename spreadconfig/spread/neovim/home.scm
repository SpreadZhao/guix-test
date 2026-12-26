;;; Neovim Guix Home layer.
;;; Guix installs `neovim' and `curl'. `lazy.nvim' manages plugins locked by
;;; `lazy-lock.json', and `nvim-treesitter' installs parsers and queries under
;;; `~/.local/share/nvim/site/'.

(define-module (spread neovim home)
  #:use-module (gnu home services)
  #:use-module (gnu packages curl)
  #:use-module (gnu services)
  #:use-module (spread files)
  #:use-module (spread packages neovim)
  #:export (neovim-home-services))

(define (neovim-home-services)
  (list
   (simple-service 'spread-neovim-packages
                   home-profile-service-type
                   (list neovim curl))
   (simple-service 'spread-neovim-env
                   home-environment-variables-service-type
                   '(("EDITOR" . "nvim")
                     ("VISUAL" . "nvim")
                     ("SUDO_EDITOR" . "nvim")))
   (simple-service 'spread-neovim-config
                   home-xdg-configuration-files-service-type
                   `(("nvim" ,(repo-link "spread/neovim/config"))))))
