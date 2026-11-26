#!/bin/bash
# Ensure eth1 always has an IPv4 address (bring NM connection up if not)
IF=eth1; CON=netplan-eth1
ip link show "$IF" 2>/dev/null | grep -q "state UP\|LOWER_UP" || exit 0
ip -4 addr show dev "$IF" | grep -q "inet " && exit 0
logger -t eth1-watchdog "no IPv4 on $IF, bringing up $CON"
nmcli con up "$CON" || { nmcli dev connect "$IF"; }
