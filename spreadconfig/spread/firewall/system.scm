;;; Host nftables firewall Guix System layer.
;;; Default-deny inbound policy matching NixOS firewall rules for SSH,
;;; ZeroTier, WeChat LAN chat-history import, TextBridge, and Waydroid.

(define-module (spread firewall system)
  #:use-module (gnu services)
  #:use-module (gnu services networking)
  #:use-module (guix gexp)
  #:export (make-nftables-ruleset
            firewall-system-services))

(define* (make-nftables-ruleset #:key
                                (allow-ssh? #t)
                                (wechat-lan-import? #t)
                                (waydroid? #t)
                                (zerotier? #t)
                                (textbridge-port 17321)
                                (textbridge-discovery-port 17322))
  (plain-file
   "nftables.conf"
   (string-append
    "table inet filter\n"
    "flush table inet filter\n"
    "\n"
    "table inet filter {\n"
    "  chain input {\n"
    "    type filter hook input priority 0; policy drop;\n"
    "\n"
    "    # Early drop of invalid connections.\n"
    "    ct state invalid drop\n"
    "\n"
    "    # Allow established and related connections.\n"
    "    ct state { established, related } accept\n"
    "\n"
    "    # Allow loopback traffic and drop spoofed loopback packets.\n"
    "    iif lo accept\n"
    "    iif != lo ip daddr 127.0.0.1/8 drop\n"
    "    iif != lo ip6 daddr ::1/128 drop\n"
    "\n"
    "    # Allow ICMP, ICMPv6, and link-local DHCPv6 replies.\n"
    "    ip protocol icmp accept\n"
    "    ip6 nexthdr icmpv6 accept\n"
    "    ip6 saddr fe80::/10 ip6 daddr fe80::/10 udp dport 546 accept comment \"DHCPv6 client\"\n"
    (if waydroid?
        "    iifname \"waydroid0\" accept comment \"Waydroid trusted interface\"\n"
        "")
    (if allow-ssh?
        "    tcp dport 22 accept comment \"SSH\"\n"
        "")
    (if zerotier?
        "    udp dport 9993 accept comment \"ZeroTier One\"\n"
        "")
    (if wechat-lan-import?
        "    ip saddr { 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16 } tcp dport 8015 accept comment \"WeChat chat-history import\"\n"
        "")
    (if textbridge-port
        (string-append "    tcp dport " (number->string textbridge-port)
                       " accept comment \"TextBridge HTTP server\"\n")
        "")
    (if textbridge-discovery-port
        (string-append "    udp dport " (number->string textbridge-discovery-port)
                       " accept comment \"TextBridge LAN discovery\"\n")
        "")
    "\n"
    "    reject with icmpx type port-unreachable\n"
    "  }\n"
    "\n"
    "  chain forward {\n"
    "    type filter hook forward priority 0; policy drop;\n"
    (if waydroid?
        (string-append
         "    iifname \"waydroid0\" accept comment \"Waydroid container egress\"\n"
         "    oifname \"waydroid0\" ct state { established, related } accept comment \"Waydroid container return\"\n")
        "")
    "  }\n"
    "\n"
    "  chain output {\n"
    "    type filter hook output priority 0; policy accept;\n"
    "  }\n"
    "}\n")))

(define* (firewall-system-services #:key
                                   (allow-ssh? #t)
                                   (wechat-lan-import? #t)
                                   (waydroid? #t)
                                   (zerotier? #t)
                                   (textbridge-port 17321)
                                   (textbridge-discovery-port 17322))
  (list
   (service nftables-service-type
            (nftables-configuration
              (ruleset (make-nftables-ruleset
                        #:allow-ssh? allow-ssh?
                        #:wechat-lan-import? wechat-lan-import?
                        #:waydroid? waydroid?
                        #:zerotier? zerotier?
                        #:textbridge-port textbridge-port
                        #:textbridge-discovery-port textbridge-discovery-port))))))
