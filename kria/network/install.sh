#!/bin/bash
# Apply the Kria network + time setup. Run on the Kria:  sudo bash install.sh
# Idempotent. Backs up the old netplan files first. Does not reboot.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "run with sudo"; exit 1; }
D="$(cd "$(dirname "$0")" && pwd)/files"
B=/etc/netplan/backup-$(date +%Y%m%d)

# --- network: one clean netplan file, NetworkManager renderer, IPv4 DHCP on eth1 ---
mkdir -p "$B"
for f in /etc/netplan/*.yaml; do
  [ "$(basename "$f")" = 01-netcfg.yaml ] && cp -n "$f" "$B/01-netcfg.yaml.prev" 2>/dev/null || mv "$f" "$B"/ 2>/dev/null || true
done
install -m 600 "$D/01-netcfg.yaml" /etc/netplan/01-netcfg.yaml
mkdir -p /etc/cloud/cloud.cfg.d
echo 'network: {config: disabled}' > /etc/cloud/cloud.cfg.d/99-disable-network-config.cfg
netplan generate

# --- watchdog: if eth1 has link but no IPv4, bring the connection up (checks every 5s) ---
install -m 755 "$D/eth1-ipv4-watchdog.sh" /usr/local/sbin/eth1-ipv4-watchdog.sh
install -m 644 "$D/eth1-ipv4-watchdog.service" /etc/systemd/system/
install -m 644 "$D/eth1-ipv4-watchdog.timer" /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now eth1-ipv4-watchdog.timer

# --- time: IST, NTP with fallbacks, save/restore clock across boots (no battery RTC) ---
timedatectl set-timezone Asia/Kolkata
timedatectl set-ntp true
mkdir -p /etc/systemd/timesyncd.conf.d
install -m 644 "$D/10-pool.conf" /etc/systemd/timesyncd.conf.d/10-pool.conf
systemctl restart systemd-timesyncd
DEBIAN_FRONTEND=noninteractive apt-get install -y fake-hwclock || true
systemctl enable fake-hwclock || true
hwclock --systohc || true
fake-hwclock save || true
echo "Done. Network changes take effect on next boot (watchdog already running)."
