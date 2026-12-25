;;; Neovim feature — Guix Home layer:
;;;   - Uses self-maintained upstream Neovim binary from `(spread packages neovim)'
;;;     (which already bundles c, diff, lua, markdown, markdown_inline, query,
;;;     vim, and vimdoc parsers).
;;;   - Exposes additional prebuilt Guix `tree-sitter-*' grammars under
;;;     `~/.local/share/nvim/site/parser/*.so' (0 local compilation, 0 global
;;;     LSPs/formatters; language toolchains come from project devShells).
;;;   - Symlinks `spread/neovim/config' directly to `~/.config/nvim' via
;;;     `repo-link' so Lua edits and `lazy-lock.json' updates live in the repo.

(define-module (spread neovim home)
  #:use-module (gnu home services)
  #:use-module (gnu packages curl)
  #:use-module (gnu packages tree-sitter)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:use-module (spread files)
  #:use-module (spread packages neovim)
  #:export (neovim-home-services))

(define %extra-tree-sitter-grammars
  (list tree-sitter-bash
        tree-sitter-cmake
        tree-sitter-cpp
        tree-sitter-gitcommit
        tree-sitter-go
        tree-sitter-gomod
        tree-sitter-html
        tree-sitter-json
        tree-sitter-nix
        tree-sitter-python
        tree-sitter-rust
        tree-sitter-scheme
        tree-sitter-toml
        tree-sitter-xml
        tree-sitter-yaml))

(define (treesitter-parser-dir grammars)
  "Build a `parser/' directory symlinking each Guix `libtree-sitter-<lang>.so'
to `<lang>.so' so vanilla Neovim loads them automatically from `site/parser/'."
  (computed-file
   "nvim-treesitter-parsers"
   #~(begin
       (use-modules (ice-9 ftw))
       (mkdir #$output)
       (for-each
        (lambda (pkg)
          (let ((dir (string-append pkg "/lib/tree-sitter")))
            (when (file-exists? dir)
              (for-each
               (lambda (entry)
                 (when (and (string-prefix? "libtree-sitter-" entry)
                            (string-suffix? ".so" entry))
                   (let ((dst (string-append
                               #$output "/"
                               (substring entry (string-length "libtree-sitter-")))))
                     (unless (file-exists? dst)
                       (symlink (string-append dir "/" entry) dst)))))
               (scandir dir)))))
        (list #$@grammars)))))

(define (neovim-home-services)
  (list
   (simple-service 'spread-neovim-packages
                   home-profile-service-type
                   (list neovim curl))
   (simple-service 'spread-neovim-env
                   home-environment-variables-service-type
                   '(("EDITOR" . "nvim")
                     ("VISUAL" . "nvim")))
   (simple-service 'spread-neovim-parsers
                   home-files-service-type
                   `((".local/share/nvim/site/parser"
                      ,(treesitter-parser-dir %extra-tree-sitter-grammars))))
   (simple-service 'spread-neovim-config
                   home-xdg-configuration-files-service-type
                   `(("nvim" ,(repo-link "spread/neovim/config"))))))
