;;; Shared color palette and typography (ported from spreadconfig palette.json
;;; and vars.nix, restricted to Noto fonts plus Symbols Nerd Font).

(define-module (spread theme)
  #:export (theme-background
            theme-red
            theme-green
            theme-yellow
            theme-blue
            theme-purple
            theme-magenta
            theme-cyan
            theme-white
            theme-bright-background
            theme-bright-dark
            theme-bright-red
            theme-bright-blue
            theme-bright-white
            theme-bright-yellow
            theme-transparent
            theme-radius
            font-sans
            font-mono
            font-serif
            font-emoji
            font-nerd
            font-nerd-mono
            strip-hash
            %theme-palette
            %theme-replacements
            %theme-hex-replacements
            %theme-all-replacements))

(define theme-background        "#000000")
(define theme-red               "#bc3f3c")
(define theme-green             "#6a9955")
(define theme-yellow            "#e6e6aa")
(define theme-blue              "#47a2ed")
(define theme-purple            "#3181a7")
(define theme-magenta           "#bc3f3c")
(define theme-cyan              "#47ccb1")
(define theme-white             "#d4d4d4")
(define theme-bright-background "#3a3a3a")
(define theme-bright-dark       "#72737a")
(define theme-bright-red        "#ff0000")
(define theme-bright-blue       "#8cd7ff")
(define theme-bright-white      "#ffffff")
(define theme-bright-yellow     "#ffc66d")

(define theme-transparent       "00000000")
(define theme-radius            "0")

(define font-sans               "Noto Sans")
(define font-mono               "Noto Sans Mono")
(define font-serif              "Noto Serif")
(define font-emoji              "Noto Color Emoji")
(define font-nerd               "Symbols Nerd Font")
(define font-nerd-mono          "Symbols Nerd Font Mono")

(define (strip-hash color)
  (if (string-prefix? "#" color)
      (substring color 1)
      color))

(define %theme-palette
  `(("theme_background"        . ,theme-background)
    ("theme_red"               . ,theme-red)
    ("theme_green"             . ,theme-green)
    ("theme_yellow"            . ,theme-yellow)
    ("theme_blue"              . ,theme-blue)
    ("theme_purple"            . ,theme-purple)
    ("theme_magenta"           . ,theme-magenta)
    ("theme_cyan"              . ,theme-cyan)
    ("theme_white"             . ,theme-white)
    ("theme_bright_background" . ,theme-bright-background)
    ("theme_bright_dark"       . ,theme-bright-dark)
    ("theme_bright_red"        . ,theme-bright-red)
    ("theme_bright_blue"       . ,theme-bright-blue)
    ("theme_bright_white"      . ,theme-bright-white)
    ("theme_bright_yellow"     . ,theme-bright-yellow)))

(define %theme-replacements
  (map (lambda (pair)
         (cons (string-append "@" (car pair) "@")
               (cdr pair)))
       %theme-palette))

(define %theme-hex-replacements
  (map (lambda (pair)
         (cons (string-append "@" (car pair) "_hex@")
               (strip-hash (cdr pair))))
       %theme-palette))

(define %theme-all-replacements
  (append %theme-replacements
          %theme-hex-replacements
          `(("@theme_transparent@" . ,theme-transparent)
            ("@theme_radius@"      . ,theme-radius)
            ("@font_sans@"      . ,font-sans)
            ("@font_mono@"      . ,font-mono)
            ("@font_serif@"     . ,font-serif)
            ("@font_emoji@"     . ,font-emoji)
            ("@font_nerd@"      . ,font-nerd)
            ("@font_nerd_mono@" . ,font-nerd-mono))))
