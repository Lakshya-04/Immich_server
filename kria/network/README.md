# Kria network and time fix

Problem: after a boot the Kria sometimes had **IPv6 only and no IPv4**, so SSH and Tailscale were unreachable until someone forced the connection up.
Cause: `50-cloud-init.yaml` (NetworkManager) and `01-netcfg.yaml` (networkd) conflicted. At boot NetworkManager adopted `eth1` as an externally configured interface and never started DHCP on it. The clock also jumped between boots because the board has no battery-backed RTC.

What this does (`sudo bash install.sh`, then reboot):

| Piece | What it does |
|---|---|
| `files/01-netcfg.yaml` | The only netplan file. NetworkManager renderer, DHCP for IPv4 on `eth1`, IPv6 and link-local off, DHCP never times out, autoconnect priority 100. |
| `files/eth1-ipv4-watchdog.*` | systemd timer, runs 5s after boot and every 5s. If `eth1` has link but no IPv4, it runs `nmcli con up netplan-eth1`. Logs to the journal as `eth1-watchdog`. |
| `files/10-pool.conf` | NTP servers (Cloudflare, Google, pool) with Ubuntu fallback. |
| `install.sh` | Also sets the time zone to Asia/Kolkata, disables cloud-init network config, and installs `fake-hwclock` so the clock is restored at boot before NTP syncs. |

Tested on a reboot: link at 22:08:53, IPv4 lease at 22:08:58, the watchdog fired once and fixed it, Tailscale reconnected, NTP synced about 90 seconds after the network came up.

Check it: `journalctl -t eth1-watchdog`, `ip -4 -br addr show eth1`, `timedatectl`.
Old netplan files are saved in `/etc/netplan/backup-<date>/`. No passwords or keys are stored here.
