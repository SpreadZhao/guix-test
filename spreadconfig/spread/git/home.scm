;;; Git Guix Home layer (package, repo-linked config, and git-ai-commit helper).

(define-module (spread git home)
  #:use-module (gnu home services)
  #:use-module (gnu packages version-control)
  #:use-module (gnu services)
  #:use-module (spread files)
  #:export (git-home-services))

(define (git-home-services)
  (list
   (simple-service 'spread-git-package
                   home-profile-service-type
                   (list git-minimal))
   (simple-service 'spread-git-config
                   home-xdg-configuration-files-service-type
                   `(("git/config" ,(repo-link "spread/git/config"))))
   (simple-service 'spread-git-scripts
                   home-files-service-type
                   `((".local/bin/git-ai-commit"
                      ,(repo-link "spread/git/scripts/git-ai-commit"))))))
