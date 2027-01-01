;;; GAOMON M5 V2 tablet preset and hotplug loader for zephyrus-m16.

(define-module (hosts zephyrus-m16 gaomon)
  #:use-module (gnu home services)
  #:use-module (gnu services base)
  #:use-module (gnu services shepherd)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (spread files)
  #:use-module (spread packages input-remapper)
  #:export (gaomon-tablet-system-services
            gaomon-tablet-home-services))

(define %gaomon-device-name "GAOMON M5 V2 Pen")
(define %gaomon-kbd-path "/dev/input/by-id/usb-GAOMON_M5_V2-if02-event-kbd")

;; Active GAOMON M5 V2 pad shortcuts (evdev keycodes -> input-remapper output).
;; Unconfigured buttons (pad5, pad6, pad7) keep tablet firmware shortcuts.
(define %gaomon-preset-entries
  '(((29 56 44) . "KEY_LEFTCTRL + KEY_LEFTSHIFT + KEY_P") ; pad1Top: Xournal++ pen
    ((23)       . "KEY_LEFTCTRL + KEY_LEFTSHIFT + KEY_E") ; pad2: I
    ((26)       . "KEY_LEFTCTRL + KEY_LEFTSHIFT + KEY_G") ; pad3: [
    ((27)       . "KEY_F13")                              ; pad4: Xournal++ laser pointer
    ((29 74)    . "KEY_LEFTCTRL + KEY_Z")))               ; pad8Bottom: Undo

(define (gaomon-preset-json)
  (string-append
   "["
   (string-join
    (map (lambda (entry)
           (let ((codes (car entry))
                 (action (cdr entry)))
             (string-append
              "{\"input_combination\":["
              (string-join
               (map (lambda (code)
                      (string-append "{\"type\":1,\"code\":"
                                     (number->string code) "}"))
                    codes)
               ",")
              "],\"target_uinput\":\"keyboard\",\"output_symbol\":"
              (toml-string action)
              "}")))
         %gaomon-preset-entries)
    ",")
   "]\n"))

(define %gaomon-loader-program
  (program-file
   "gaomon-input-remapper-load"
   #~(begin
       (let ((wait? (member "--wait" (cdr (command-line)))))
         (when (file-exists? #$%gaomon-kbd-path)
           (setenv "USER" "spreadzhao")
           (setenv "HOME" "/home/spreadzhao")
           (setenv "XDG_CONFIG_HOME" "/home/spreadzhao/.config")
           ;; Ignore loader failures so an unavailable tablet or starting daemon
           ;; cannot block boot or udev workers. When invoked with --wait from
           ;; Shepherd at boot, retry briefly while input-remapper-service
           ;; finishes acquiring inputremapper.Control on D-Bus.
           (let loop ((attempts (if wait? 10 1)))
             (let ((status
                    (false-if-exception
                     (system* #$(file-append input-remapper
                                             "/bin/input-remapper-control")
                              "--command" "start"
                              "--device" #$%gaomon-device-name
                              "--preset" "gaomon-m5"
                              "--config-dir" "/home/spreadzhao/.config/input-remapper-2"))))
               (when (and (not (and (integer? status) (zero? status)))
                          (> attempts 1))
                 (sleep 1)
                 (loop (- attempts 1)))))))
       (exit 0))))

(define (gaomon-tablet-system-services)
  (list
   (simple-service 'zephyrus-gaomon-udev
                   udev-service-type
                   (list
                    (file->udev-rule
                     "99-gaomon-input-remapper.rules"
                     (mixed-text-file
                      "99-gaomon-input-remapper.rules"
                      "ACTION==\"add\", SUBSYSTEM==\"input\", KERNEL==\"event*\", "
                      "ENV{ID_VENDOR_ID}==\"256c\", ENV{ID_MODEL_ID}==\"200e\", "
                      "ENV{ID_USB_INTERFACE_NUM}==\"02\", ENV{ID_INPUT_KEYBOARD}==\"1\", "
                      "RUN+=\"" %gaomon-loader-program "\"\n"))))
   (simple-service 'zephyrus-gaomon-shepherd
                   shepherd-root-service-type
                   (list
                    (shepherd-service
                      (provision '(gaomon-input-remapper))
                      (requirement '(input-remapper udev guix-home-spreadzhao))
                      (one-shot? #t)
                      (documentation "Load the GAOMON M5 V2 input-remapper preset when attached.")
                      (start #~(lambda _
                                 (system* #$%gaomon-loader-program "--wait")
                                 #t)))))))

(define (gaomon-tablet-home-services)
  (list
   (simple-service 'zephyrus-gaomon-config
                   home-xdg-configuration-files-service-type
                   `(("input-remapper-2/config.json"
                      ,(plain-file
                        "input-remapper-config.json"
                        (string-append
                         "{\"version\":"
                         (toml-string (package-version input-remapper))
                         ",\"autoload\":{}}\n")))
                     ("input-remapper-2/xmodmap.json"
                      ,(plain-file "input-remapper-xmodmap.json" "{}\n"))
                     (,(string-append "input-remapper-2/presets/"
                                      %gaomon-device-name
                                      "/gaomon-m5.json")
                      ,(plain-file "gaomon-m5.json" (gaomon-preset-json)))))))
