#!/usr/bin/bash
set -euo pipefail
export PATH=/usr/bin:/usr/sbin
[[ $EUID == 0 && $# == 1 ]] || { echo 'Usage (root): install.sh {stage|activate}' >&2; exit 2; }
base=/etc/systemd/resolved.conf.d/90-secure-dns.conf
case $1 in
activate)
  [[ ! -e $base && ! -L $base ]]
  systemctl is-active --quiet secure-dns-proxy@private.service
  systemctl enable secure-dns-proxy@private.service >/dev/null
  tmp=$(mktemp "${base%/*}/.secure-dns.XXXXXXXX")
  trap 'rm -f -- "$tmp"' EXIT
  printf '[Resolve]\nDNS=\nDNS=127.0.0.1:5300\nFallbackDNS=\nDomains=\nDomains=~.\nDNSOverTLS=no\n' >"$tmp"
  chmod 644 "$tmp"
  ln -- "$tmp" "$base"
  if ! systemctl reload systemd-resolved.service; then
    rm -f -- "$base"
    systemctl reload systemd-resolved.service
    exit 1
  fi
  exit ;;
stage) ;;
*) exit 2 ;;
esac
cd -- "$(dirname -- "$0")"
[[ $(readlink -f /etc/resolv.conf) == /run/systemd/resolve/stub-resolv.conf ]]
for unit in NetworkManager systemd-resolved; do systemctl is-active --quiet "$unit"; done
command -v dnscrypt-proxy >/dev/null || { echo 'Install the distro dnscrypt-proxy package first.' >&2; exit 1; }
for path in /etc/secure-dns "$base" /usr/local/bin/secure-dns /etc/systemd/system/secure-dns-proxy@.service /etc/systemd/system/secure-dns-hotel.{timer,service} /etc/NetworkManager/dispatcher.d/90-secure-dns; do
  [[ ! -e $path && ! -L $path ]] || { echo "Already exists: $path" >&2; exit 1; }
done
for provider in private backup; do dnscrypt-proxy -config "$provider.toml" -check; done
install -d -m755 /etc/secure-dns /etc/systemd/resolved.conf.d
install -m644 -- private.toml backup.toml /etc/secure-dns/
install -m755 -- secure-dns /usr/local/bin/secure-dns
install -m644 -- secure-dns-proxy@.service secure-dns-hotel.timer secure-dns-hotel.service /etc/systemd/system/
install -m755 -- nm-dispatcher /etc/NetworkManager/dispatcher.d/90-secure-dns
systemctl daemon-reload
systemctl start secure-dns-proxy@private.service secure-dns-proxy@backup.service
