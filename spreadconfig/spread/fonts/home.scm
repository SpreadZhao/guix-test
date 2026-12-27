;;; Fonts and Fontconfig Guix Home layer.
;;; Installs only Noto fonts and Symbols-only Nerd Font, with generic family
;;; fallbacks and RGB subpixel antialiasing.

(define-module (spread fonts home)
  #:use-module (gnu home services)
  #:use-module (gnu home services fontutils)
  #:use-module (gnu packages fonts)
  #:use-module (gnu packages fontutils)
  #:use-module (gnu services)
  #:use-module (spread theme)
  #:export (fonts-home-services))

(define (font-alias generic families)
  `(alias (family ,generic)
          (prefer ,@(map (lambda (f) `(family ,f)) families))))

(define %fontconfig-rules
  `((match (@ (target "font"))
      (edit (@ (name "antialias") (mode "assign")) (bool "true"))
      (edit (@ (name "rgba") (mode "assign")) (const "rgb")))
    ,(font-alias "emoji" (list font-emoji))
    ,(font-alias "monospace"
                 (list font-mono
                       "Noto Sans Mono CJK SC"
                       "Noto Sans Mono CJK HK"
                       "Noto Sans Mono CJK TC"
                       "Noto Sans Mono CJK JP"
                       "Noto Sans Mono CJK KR"
                       font-nerd-mono
                       font-emoji))
    ,(font-alias "sans-serif"
                 (list font-sans
                       "Noto Sans CJK SC"
                       "Noto Sans CJK HK"
                       "Noto Sans CJK TC"
                       "Noto Sans CJK JP"
                       "Noto Sans CJK KR"
                       font-emoji))
    ,(font-alias "serif"
                 (list font-serif
                       "Noto Serif CJK SC"
                       "Noto Serif CJK HK"
                       "Noto Serif CJK TC"
                       "Noto Serif CJK JP"
                       "Noto Serif CJK KR"
                       font-emoji))))

(define (fonts-home-services)
  (list
   (simple-service 'spread-fonts-packages
                   home-profile-service-type
                   (list fontconfig
                         font-google-noto
                         font-google-noto-sans-cjk
                         font-google-noto-serif-cjk
                         font-google-noto-emoji
                         font-nerd-symbols))
   (simple-service 'spread-fontconfig
                   home-fontconfig-service-type
                   %fontconfig-rules)))
