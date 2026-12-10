<p align="center"><img src="docs/logo.svg" width="104" alt=""></p>

<h1 align="center">Omarchy Secure DNS</h1>

<p align="center"><b>Encrypted DNS by default. A five-minute pass for hotel Wi-Fi.</b><br>
Quad9 over HTTPS for the whole machine, with a small control next to Omarchy’s network icon.</p>

---

Omarchy Secure DNS sends ordinary system DNS queries to Quad9 over HTTPS. Tailscale MagicDNS stays on its own route. If a captive portal needs the Wi-Fi network’s DNS, open the **DNS** widget, choose **Hotel sign-in**, and switch back when you’re through. If you forget, systemd restores private DNS for you.

## What you get

- **Private by default.** Quad9 over HTTPS with two Quad9 endpoints. Ordinary public lookups do not silently fall back to plaintext.
- **Hotel sign-in.** Temporarily use the current Wi-Fi network’s DNS. Works only with one active uplink, on Wi-Fi. Private DNS returns after five minutes of awake time, on a NetworkManager link change, or on reboot.
- **Independent backup.** Switch to Cloudflare over HTTPS if Quad9 itself is down. It’s manual, not a second provider that receives everyday queries.
- **One small widget.** The **DNS** button opens a native Omarchy popup, and the same controls work from the terminal.

## Install

For **Arch/Omarchy** with NetworkManager, `systemd-resolved`, and `/etc/resolv.conf` using the systemd-resolved stub. No custom package repository. Review the installer before running it as root.

```sh
git clone https://github.com/MQ37/omarchy-secure-dns.git
cd omarchy-secure-dns
sudo pacman -S --needed dnscrypt-proxy
sudo bash install.sh stage
```

Staging starts two loopback-only proxies without changing the system resolver. Leave the distro’s stock `dnscrypt-proxy` unit disabled. Check both proxies:

```sh
dnscrypt-proxy -config /etc/secure-dns/private.toml -resolve example.com
dnscrypt-proxy -config /etc/secure-dns/backup.toml -resolve example.com
```

From a local terminal, activate and check for **`"doh"`** in the TXT answer:

```sh
sudo bash install.sh activate
secure-dns status
resolvectl --cache=no --type=TXT query proto.on.quad9.net.
```

Quad9’s [browser check](https://on.quad9.net/) verifies the browser’s resolver, which can differ from the system resolver. If activating over SSH, arm a local systemd rollback timer to run `uninstall.sh deactivate` from an absolute path. Cancel it only after a **new** SSH connection, public DNS, and any private VPN names all work.

### Optional: add it to the Omarchy bar

```sh
mkdir -p ~/.config/omarchy/plugins
cp -rT omarchy ~/.config/omarchy/plugins/local.secure-dns
omarchy plugin validate ~/.config/omarchy/plugins/local.secure-dns
omarchy bar put local.secure-dns --after omarchy.network
```

Click **DNS** beside the network icon. Mode changes use normal polkit authorization.

## Modes

| Mode | Command | What it does |
| --- | --- | --- |
| **Private** | `secure-dns private` | Use Quad9 over HTTPS. Default on boot. |
| **Hotel sign-in** | `secure-dns hotel` | Temporarily use Wi-Fi DNS. Open Omarchy’s Wi-Fi sign-in panel, then restore private DNS when done. |
| **Cloudflare backup** | `secure-dns backup` | Use Cloudflare over HTTPS until you switch back or reboot. |

`secure-dns status` reports the current system resolver mode. Hotel mode is **system-wide and unencrypted**: background apps can also send DNS queries to the Wi-Fi network while it’s on. Use it only when the sign-in page needs it.

## How it fits

`systemd-resolved` remains the system resolver. It sends ordinary public DNS to the loopback proxy. `dnscrypt-proxy` sends those requests to a fixed set of HTTPS endpoints; it does not use a public plaintext bootstrap resolver. More-specific link domains, including Tailscale’s split DNS, still take precedence. Apps with their own DNS can bypass the system resolver. Encrypted DNS protects the path to the resolver; it does not make browsing anonymous.

## Undo

```sh
sudo bash uninstall.sh deactivate  # restore the previous system DNS; keep installed files
sudo bash uninstall.sh remove      # also remove the source-installed system files
```

The original resolver configuration and the distro package remain. Remove the optional widget with Omarchy’s bar and plugin controls.
