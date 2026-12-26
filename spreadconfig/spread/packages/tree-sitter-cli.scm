;;; Personal Guix package: tree-sitter-cli (official Linux x86_64 release binary).
;;; Pulled on demand via `guix shell' when compiling Tree-sitter parsers (not
;;; installed in Home) to satisfy nvim-treesitter's >= 0.26.1 requirement.

(define-module (spread packages tree-sitter-cli)
  #:use-module (gnu packages base)
  #:use-module (gnu packages gcc)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:use-module (nonguix build-system binary)
  #:export (tree-sitter-cli))

(define-public tree-sitter-cli
  (package
    (name "tree-sitter-cli")
    (version "0.27.3")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/tree-sitter/tree-sitter/releases/download/v"
             version "/tree-sitter-linux-x64.gz"))
       (sha256
        (base32 "0vicpgmfw6gyqbsyrmbamyygnvdx74avfxz7vp7scapb1ci4j9vy"))))
    (build-system binary-build-system)
    (arguments
     (list
      #:patchelf-plan
      #~'(("tree-sitter" ("glibc" "gcc")))
      #:install-plan
      #~'(("tree-sitter" "bin/"))
      #:phases
      #~(modify-phases %standard-phases
          (replace 'unpack
            (lambda* (#:key source #:allow-other-keys)
              (copy-file source "tree-sitter.gz")
              (invoke "gzip" "-d" "tree-sitter.gz")
              (chmod "tree-sitter" #o755)))
          (delete 'strip))))
    (inputs (list glibc (list gcc "lib")))
    (supported-systems '("x86_64-linux"))
    (home-page "https://tree-sitter.github.io/tree-sitter/")
    (synopsis "Incremental parsing library CLI (upstream binary release)")
    (description
     "This package provides the Tree-sitter command-line tool for generating
and compiling grammars, packaged from the official Linux x86_64 release
binary.")
    (license license:expat)))
