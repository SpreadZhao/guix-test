;;; Runtime secrets CLI tools (Guix Home layer).

(define-module (spread secrets home)
  #:use-module (gnu home services)
  #:use-module (gnu packages golang-crypto)
  #:use-module (gnu packages password-utils)
  #:use-module (gnu services)
  #:export (secrets-home-services))

(define (secrets-home-services)
  (list
   (simple-service 'spread-secrets-packages
                   home-profile-service-type
                   (list age sops ssh-to-age))))
