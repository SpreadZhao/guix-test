;;; Shared color palette (ported from spreadconfig/profiles/home/modules/palette.json).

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
            %theme-palette
            %theme-replacements))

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
