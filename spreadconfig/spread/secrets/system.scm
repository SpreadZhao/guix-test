;;; Runtime secrets Guix System layer (sops-guix + age on /run/secrets ramfs).
;;; The master age identity lives outside /gnu/store at %default-age-key-file
;;; (root:root 0600, provisioned once via `sops-key init').

(define-module (spread secrets system)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:use-module (sops secrets)
  #:use-module (sops services sops)
  #:export (%default-age-key-file
            %gh-hosts-secret-path
            secrets-system-services))

(define %default-age-key-file
  "/var/lib/spreadconfig/age/key.txt")

(define %gh-hosts-secret-path
  "/run/secrets/gh-hosts")

(define* (secrets-system-services
          #:key
          (secrets-file (local-file "../../secrets/secrets.yaml"
                                    "secrets.yaml"))
          (age-key-file %default-age-key-file))
  (list
   (service sops-secrets-service-type
            (sops-service-configuration
              (age-key-file age-key-file)
              (generate-key? #f)
              (secrets
               (list (sops-secret
                       (key '("gh-hosts"))
                       (file secrets-file)
                       (user "spreadzhao")
                       (group "users")
                       (output-type "yaml")
                       (permissions #o400))))))))
