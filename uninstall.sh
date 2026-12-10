#!/usr/bin/bash
set -euo pipefail
export PATH=/usr/bin:/usr/sbin
[[ $EUID == 0 && $# == 1 ]] || { echo 'Usage (root): uninstall.sh {deactivate|remove}' >&2; exit 2; }
case $1 in deactivate|remove) ;; *) exit 2 ;; esac
rm -f -- /run/systemd/resolved.conf.d/99-secure-dns-mode.conf /etc/systemd/resolved.conf.d/90-secure-dns.conf
systemctl reload systemd-resolved.service
systemctl stop secure-dns-hotel.timer
systemctl disable --now secure-dns-proxy@private.service
systemctl stop secure-dns-proxy@backup.service
if [[ $1 == remove ]]; then
  rm -f -- /etc/NetworkManager/dispatcher.d/90-secure-dns /etc/systemd/system/secure-dns-{proxy@.service,hotel.timer,hotel.service} /usr/local/bin/secure-dns /etc/secure-dns/{private,backup}.toml
  rmdir -- /etc/secure-dns
  systemctl daemon-reload
fi
