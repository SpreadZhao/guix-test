;;; Neovim Guix Home layer.
;;; Guix installs `neovim' and `curl'. `lazy.nvim' manages plugins locked by
;;; `lazy-lock.json', and `nvim-treesitter' installs parsers and queries under
;;; `~/.local/share/nvim/site/'.

(define-module (spread neovim home)
  #:use-module (gnu home services)
  #:use-module (gnu packages curl)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:use-module (spread desktop home)
  #:use-module (spread files)
  #:use-module (spread packages neovim)
  #:export (neovim-home-services))

(define %neovim-mime-types
  '("application/json"
    "application/schema+json"
    "application/sql"
    "application/toml"
    "application/x-ndjson"
    "application/x-shellscript"
    "application/xml"
    "application/yaml"
    "inode/x-empty"
    "text/css"
    "text/english"
    "text/javascript"
    "text/markdown"
    "text/plain"
    "text/rust"
    "text/vnd.trolltech.linguist"
    "text/x-asm"
    "text/x-awk"
    "text/x-c"
    "text/x-c++"
    "text/x-c++hdr"
    "text/x-c++src"
    "text/x-chdr"
    "text/x-cmake"
    "text/x-csrc"
    "text/x-diff"
    "text/x-gawk"
    "text/x-go"
    "text/x-java"
    "text/x-kotlin"
    "text/x-lisp"
    "text/x-lua"
    "text/x-m4"
    "text/x-makefile"
    "text/x-moc"
    "text/x-msdos-batch"
    "text/x-nawk"
    "text/x-objective-c"
    "text/x-pascal"
    "text/x-perl"
    "text/x-php"
    "text/x-po"
    "text/x-python"
    "text/x-python3"
    "text/x-ruby"
    "text/x-script.python"
    "text/x-shellscript"
    "text/x-tcl"
    "text/x-tex"
    "text/x-yaml"
    "text/xml"
    "text/yaml"))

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
                   `(("nvim" ,(repo-link "spread/neovim/config"))))
   (simple-service 'spread-neovim-desktop
                   home-files-service-type
                   `((".local/share/applications/org.neovim.nvim.desktop"
                      ,(plain-file
                        "org.neovim.nvim.desktop"
                        (string-append
                         "[Desktop Entry]\n"
                         "Name=Neovim wrapper\n"
                         "GenericName=Text Editor\n"
                         "Comment=Edit text files\n"
                         "Exec=" %repo-runtime-dir "/spread/neovim/nvim-desktop-launch %U\n"
                         "Icon=nvim\n"
                         "Terminal=false\n"
                         "Type=Application\n"
                         "Categories=Utility;TextEditor;Development;\n"
                         "MimeType=" (string-join %neovim-mime-types ";") ";\n"
                         "StartupNotify=false\n"
                         "Keywords=Text;editor;\n"
                         "TryExec=nvim\n")))))
   (simple-service 'spread-neovim-mime
                   home-mimeapps-service-type
                   (map (lambda (mime) (cons mime "org.neovim.nvim.desktop"))
                        %neovim-mime-types))))
