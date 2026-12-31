;;; Chromium system-wide policies and initial preferences.

(define-module (spread chromium system)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:export (chromium-system-services))

(define (chromium-system-services)
  (list
   (simple-service 'spread-chromium-policies
                   etc-service-type
                   `(("chromium/policies/managed/default.json"
                      ,(plain-file
                        "chromium-managed-default.json"
                        "{\"ExtensionInstallForcelist\":[\"mmlmfjhmonkocbjadbfplnigmagldckm\"]}\n"))
                     ("chromium/policies/recommended/extra.json"
                      ,(plain-file
                        "chromium-recommended-extra.json"
                        "{\"BookmarkBarEnabled\":true}\n"))
                     ;; Kept for NixOS parity; Guix ungoogled-chromium is
                     ;; unpatched for /etc/chromium/initial_preferences and
                     ;; reads master_preferences from its store lib/ directory.
                     ("chromium/initial_preferences"
                      ,(plain-file
                        "chromium-initial-preferences.json"
                        "{\"vertical_tabs\":{\"enabled\":true}}\n"))))))
