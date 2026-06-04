#!/bin/bash
set -euo pipefail

modprobe tcp_bbr 2>/dev/null || true

sysctl -w net.ipv4.tcp_congestion_control=bbr
sysctl -w net.core.default_qdisc=fq
sysctl -w net.ipv4.tcp_slow_start_after_idle=0
sysctl -w net.ipv4.tcp_adv_win_scale=2
sysctl -w net.core.netdev_max_backlog=8192
sysctl -w net.core.netdev_budget=600
sysctl -w net.core.netdev_budget_usecs=4000
sysctl -w net.core.rmem_max=16777216
sysctl -w net.core.wmem_max=16777216
sysctl -w net.ipv4.tcp_rmem="4096 2097152 16777216"
sysctl -w net.ipv4.tcp_wmem="4096 2097152 16777216"
