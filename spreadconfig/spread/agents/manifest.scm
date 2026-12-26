;;; Independent Guix profile manifest for fast-moving CLI agents.
;;; Built and switched via `sgs agents build|switch'.

(use-modules (guix profiles)
             (spread packages antigravity-cli)
             (spread packages claude-code)
             (spread packages codex))

(packages->manifest
 (list antigravity-cli
       claude-code
       codex))
