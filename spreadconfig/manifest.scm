;;; Guix devShell manifest for editing spreadconfig (LSP & formatters live
;;; strictly in project devShells rather than the global Home profile).

(specifications->manifest
 (list "shfmt"
       "shellcheck"
       "lua-language-server"))
