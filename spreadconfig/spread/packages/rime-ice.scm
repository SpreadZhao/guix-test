;;; Rime-ice schema/dictionary data and fcitx5-rime configured to use it.

(define-module (spread packages rime-ice)
  #:use-module (gnu packages fcitx5)
  #:use-module (guix build-system copy)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (rime-ice
            fcitx5-rime-ice))

(define-public rime-ice
  (package
    (name "rime-ice")
    (version "2026.06.30")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/iDvel/rime-ice/archive/refs/tags/"
             version ".tar.gz"))
       (file-name (string-append name "-" version ".tar.gz"))
       (sha256
        (base32 "0xqiza9cxfk2mlqzp298w8sabm9k71c7zz0avma28pjjykv8l7df"))))
    (build-system copy-build-system)
    (arguments
     (list
      #:install-plan #~'(("." "share/rime-data"))
      #:phases
      #~(modify-phases %standard-phases
          (add-before 'install 'prepare-rime-data
            (lambda _
              (for-each (lambda (path)
                          (when (file-exists? path)
                            (delete-file-recursively path)))
                        '(".github" ".gitignore" "others" "README.md"))
              (rename-file "default.yaml" "rime_ice_suggestion.yaml")
              ;; Provide an empty base default.yaml so user default.custom.yaml
              ;; controls schema selection.
              (call-with-output-file "default.yaml" (const #t))
              ;; Guix librime embeds LuaJIT (Lua 5.1 patterns), which rejects
              ;; \0 inside [...] character classes.
              (substitute* "lua/pin_cand_filter.lua"
                (("local delimiter = \"\\\\0\"")
                 "local delimiter = \"\\31\"")))))))
    (home-page "https://github.com/iDvel/rime-ice")
    (synopsis "Long-term maintained Rime simplified Chinese configuration")
    (description
     "Rime-ice provides a Rime schema, Lua scripts, and simplified Chinese
dictionaries for @code{fcitx5-rime}.")
    (license license:gpl3+)))

(define-public fcitx5-rime-ice
  (package
    (inherit fcitx5-rime)
    (name "fcitx5-rime-ice")
    (inputs
     (modify-inputs (package-inputs fcitx5-rime)
       (replace "rime-data" rime-ice)))))
