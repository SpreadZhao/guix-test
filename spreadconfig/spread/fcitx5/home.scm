;;; Fcitx5 Wayland input method and Rime-ice configuration.

(define-module (spread fcitx5 home)
  #:use-module (gnu home services)
  #:use-module (gnu home services shepherd)
  #:use-module (gnu packages fcitx5)
  #:use-module (guix gexp)
  #:use-module (spread files)
  #:use-module (spread packages rime-ice)
  #:use-module (spread packages textbridge)
  #:use-module (spread theme)
  #:export (fcitx5-home-services))

(define %fcitx5-config
  "[Behavior]
ActiveByDefault=False
AllowInputMethodForPassword=False
AutoSavePeriod=30
CompactInputMethodInformation=True
CustomXkbOption=
DefaultPageSize=5
DisabledAddons=clipboard
EnabledAddons=
OverrideXkbOption=False
PreeditEnabledByDefault=False
PreloadInputMethod=True
ShareInputState=No
ShowFirstInputMethodInformation=True
ShowInputMethodInformation=True
ShowPreeditForPassword=False
resetStateWhenFocusIn=No
showInputMethodInformationWhenFocusIn=False

[Hotkey]
AltTriggerKeys=
EnumerateBackwardKeys=
EnumerateGroupBackwardKeys=
EnumerateGroupForwardKeys=
EnumerateSkipFirst=False
EnumerateWithTriggerKeys=True
ModifierOnlyKeyTimeout=250
TriggerKeys=

[Hotkey/ActivateKeys]
0=Hangul_Hanja

[Hotkey/DeactivateKeys]
0=Hangul_Romaja

[Hotkey/EnumerateForwardKeys]
0=Control+Alt+space

[Hotkey/NextCandidate]
0=Tab

[Hotkey/NextPage]
0=Down

[Hotkey/PrevCandidate]
0=Shift+Tab

[Hotkey/PrevPage]
0=Up

[Hotkey/TogglePreedit]
0=Control+Alt+P
")

(define %fcitx5-profile
  "[GroupOrder]
0=Default

[Groups/0]
Default Layout=us
DefaultIM=rime
Name=Default

[Groups/0/Items/0]
Layout=
Name=rime

[Groups/0/Items/1]
Layout=
Name=keyboard-us
")

(define %fcitx5-classicui-conf
  (string-append
   "DarkTheme=default-dark\n"
   "EnableFractionalScale=True\n"
   "Font=\"" font-sans " 18\"\n"
   "ForceWaylandDPI=0\n"
   "MenuFont=\"" font-sans " 10\"\n"
   "PerScreenDPI=False\n"
   "PreferTextIcon=True\n"
   "ShowLayoutNameInIcon=True\n"
   "Theme=default-dark\n"
   "TrayFont=\"" font-sans " 10\"\n"
   "TrayOutlineColor=#000000\n"
   "TrayTextColor=#ffffff\n"
   "UseAccentColor=False\n"
   "UseDarkTheme=False\n"
   "UseInputMethodLanguageToDisplayText=True\n"
   "Vertical Candidate List=False\n"
   "WheelForPaging=True\n"))

(define %fcitx5-clipboard-conf
  "[TriggerKey]
")

(define %fcitx5-keyboard-conf
  "Choose Modifier=Alt
EnableEmoji=True
EnableHintByDefault=False
EnableLongPress=False
EnableQuickPhraseEmoji=True
PageSize=9
UseNewComposeBehavior=True

[Hint Trigger]
0=Control+Alt+H

[LongPressBlocklist]
0=konsole
1=org.kde.konsole

[NextCandidate]
0=Tab

[One Time Hint Trigger]
0=Control+Alt+J

[PrevCandidate]
0=Shift+Tab
")

(define %fcitx5-unicode-conf
  "DirectUnicodeMode=
")

(define (fcitx5-home-services)
  (list
   (simple-service 'spread-fcitx5-packages
                   home-profile-service-type
                   (list fcitx5
                         fcitx5-rime-ice
                         fcitx5-textbridge
                         fcitx5-gtk
                         (list fcitx5-gtk "gtk3")
                         fcitx5-gtk4
                         fcitx5-qt))
   (simple-service 'spread-fcitx5-env-vars
                   home-environment-variables-service-type
                   '(("XMODIFIERS" . "@im=fcitx")
                     ("SDL_IM_MODULE" . "fcitx")
                     ("GLFW_IM_MODULE" . "ibus")))
   (simple-service 'spread-fcitx5-config
                   home-xdg-configuration-files-service-type
                   `(("fcitx5/config"
                      ,(plain-file "fcitx5-config" %fcitx5-config))
                     ("fcitx5/profile"
                      ,(plain-file "fcitx5-profile" %fcitx5-profile))
                     ("fcitx5/conf/classicui.conf"
                      ,(plain-file "fcitx5-classicui.conf"
                                   %fcitx5-classicui-conf))
                     ("fcitx5/conf/clipboard.conf"
                      ,(plain-file "fcitx5-clipboard.conf"
                                   %fcitx5-clipboard-conf))
                     ("fcitx5/conf/keyboard.conf"
                      ,(plain-file "fcitx5-keyboard.conf"
                                   %fcitx5-keyboard-conf))
                     ("fcitx5/conf/unicode.conf"
                      ,(plain-file "fcitx5-unicode.conf"
                                   %fcitx5-unicode-conf))
                     ;; Shepherd owns the fcitx5 lifecycle under sway-session.
                     ("autostart/org.fcitx.Fcitx5.desktop"
                      ,(plain-file "org.fcitx.Fcitx5.desktop"
                                   "[Desktop Entry]\nType=Application\nName=Fcitx 5\nHidden=true\n"))))
   (simple-service 'spread-rime-files
                   home-files-service-type
                   `((".local/share/fcitx5/rime/rime-data"
                      ,(file-append rime-ice "/share/rime-data"))
                     (".local/share/fcitx5/rime/default.custom.yaml"
                      ,(repo-link "spread/fcitx5/rime/default.custom.yaml"))
                     (".local/share/fcitx5/rime/rime_ice.custom.yaml"
                      ,(repo-link "spread/fcitx5/rime/rime_ice.custom.yaml"))))
   (simple-service 'spread-fcitx5-shepherd
                   home-shepherd-service-type
                   (list
                    ;; Compositor-bound Wayland input method daemon.
                    (shepherd-service
                      (provision '(fcitx5))
                      (requirement '(dbus sway-session))
                      (auto-start? #f)
                      (respawn? #f)
                      (modules '((shepherd support) (srfi srfi-1)))
                      (documentation
                       "Run Fcitx5 Wayland input method daemon.")
                      (start
                       #~(lambda _
                           (let* ((home (or (getenv "HOME")
                                            (passwd:dir (getpwuid (getuid)))))
                                  (addon-dir
                                   (string-append home "/.guix-home/profile/lib/fcitx5"))
                                  (env (cons (string-append "FCITX_ADDON_DIRS=" addon-dir)
                                             (remove (lambda (entry)
                                                       (string-prefix? "FCITX_ADDON_DIRS=" entry))
                                                     (environ)))))
                             ((make-forkexec-constructor
                               (list #$(file-append fcitx5 "/bin/fcitx5"))
                               #:environment-variables env
                               #:log-file
                               (string-append %user-log-dir "/fcitx5.log"))))))
                      (stop #~(make-kill-destructor)))))))
