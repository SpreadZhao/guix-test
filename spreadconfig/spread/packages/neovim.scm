;;; Personal Guix package: neovim (official Linux x86_64 release binary).
;;; Maintained directly in spreadconfig so we track upstream Neovim releases
;;; without waiting for Guix upstream or compiling from source.

(define-module (spread packages neovim)
  #:use-module (gnu packages base)
  #:use-module (gnu packages gcc)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:use-module (nonguix build-system binary)
  #:export (neovim))

(define-public neovim
  (package
    (name "neovim")
    (version "0.13.0")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/neovim/neovim/releases/download/v"
             version "/nvim-linux-x86_64.tar.gz"))
       (sha256
        (base32 "1805m1bvinhhc4yrqf1l8xr7253mw2wzcdv2k1d8p4p1yir9ywn5"))))
    (build-system binary-build-system)
    (arguments
     (list
      #:patchelf-plan
      #~'(("bin/nvim" ("glibc" "gcc"))
          ("lib/nvim/parser/lua.so" ("glibc"))
          ("lib/nvim/parser/markdown.so" ("glibc"))
          ("lib/nvim/parser/markdown_inline.so" ("glibc"))
          ("lib/nvim/parser/vim.so" ("glibc")))
      #:install-plan
      #~'(("bin" "bin")
          ("lib" "lib")
          ("share" "share"))
      #:phases
      #~(modify-phases %standard-phases
          (delete 'strip))))
    (inputs (list glibc (list gcc "lib")))
    (supported-systems '("x86_64-linux"))
    (home-page "https://neovim.io")
    (synopsis "Hyperextensible Vim-based text editor (upstream binary release)")
    (description
     "Neovim packaged directly from the official Linux x86_64 release tarball,
including its bundled parsers (c, diff, lua, markdown, markdown_inline, query,
vim, vimdoc).")
    (license license:asl2.0)))
