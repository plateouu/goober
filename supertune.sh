#!/usr/bin/env bash
###############################################################################
# Safe server optimization script for existing Minecraft hosts.
# Applies runtime-only tuning for networking, VM, and CPU behavior.
# Does not install kernels, edit GRUB, create services, or reinstall anything.
###############################################################################
set -euo pipefail

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'

log()  { echo -e "${GREEN}[+]${NC} $*"; }
warn() { echo -e "${YELLOW}[!]${NC} $*"; }
err()  { echo -e "${RED}[x]${NC} $*"; }

[[ $EUID -ne 0 ]] && { err "Run as root: sudo bash $0"; exit 1; }

set_sysctl() {
    local key="$1"
    local value="$2"
    sysctl -w "${key}=${value}" >/dev/null 2>&1 || warn "Skipping unsupported sysctl: ${key}"
}

echo "Applying safe runtime optimizations for an already-built server..."

log "Tuning network stack..."
set_sysctl net.core.rmem_default 1048576
set_sysctl net.core.wmem_default 1048576
set_sysctl net.core.rmem_max 16777216
set_sysctl net.core.wmem_max 16777216
set_sysctl net.core.netdev_max_backlog 65536
set_sysctl net.core.somaxconn 65535
set_sysctl net.core.optmem_max 2097152
set_sysctl net.core.netdev_budget 600
set_sysctl net.core.netdev_budget_usecs 8000
set_sysctl net.ipv4.tcp_rmem "4096 2097152 16777216"
set_sysctl net.ipv4.tcp_wmem "4096 2097152 16777216"
set_sysctl net.ipv4.udp_rmem_min 8192
set_sysctl net.ipv4.udp_wmem_min 8192
set_sysctl net.ipv4.tcp_fastopen 3
set_sysctl net.ipv4.tcp_tw_reuse 1
set_sysctl net.ipv4.tcp_fin_timeout 10
set_sysctl net.ipv4.tcp_slow_start_after_idle 0
set_sysctl net.ipv4.tcp_mtu_probing 1
set_sysctl net.ipv4.tcp_timestamps 1
set_sysctl net.ipv4.tcp_sack 1
set_sysctl net.ipv4.tcp_window_scaling 1
set_sysctl net.ipv4.tcp_no_metrics_save 1
set_sysctl net.ipv4.tcp_ecn 1
set_sysctl net.ipv4.tcp_adv_win_scale 2
set_sysctl net.ipv4.tcp_max_syn_backlog 65536
set_sysctl net.ipv4.tcp_max_tw_buckets 2000000
set_sysctl net.ipv4.tcp_syncookies 1
set_sysctl net.ipv4.tcp_keepalive_time 60
set_sysctl net.ipv4.tcp_keepalive_intvl 10
set_sysctl net.ipv4.tcp_keepalive_probes 6

if grep -q bbr /proc/sys/net/ipv4/tcp_available_congestion_control 2>/dev/null; then
    modprobe sch_fq 2>/dev/null || true
    modprobe tcp_bbr 2>/dev/null || true
    set_sysctl net.ipv4.tcp_congestion_control bbr
    set_sysctl net.core.default_qdisc fq
    log "BBR congestion control enabled"
else
    set_sysctl net.ipv4.tcp_congestion_control cubic
    warn "BBR not available, using CUBIC"
fi

set_sysctl net.ipv6.conf.all.accept_ra 2
set_sysctl net.ipv4.neigh.default.gc_thresh1 4096
set_sysctl net.ipv4.neigh.default.gc_thresh2 8192
set_sysctl net.ipv4.neigh.default.gc_thresh3 16384

log "Tuning VM and memory..."
set_sysctl vm.swappiness 10
set_sysctl vm.vfs_cache_pressure 50
set_sysctl vm.dirty_ratio 10
set_sysctl vm.dirty_background_ratio 5
set_sysctl vm.dirty_expire_centisecs 1500
set_sysctl vm.dirty_writeback_centisecs 500
set_sysctl vm.page-cluster 0
set_sysctl vm.zone_reclaim_mode 0
set_sysctl vm.compaction_proactiveness 0
set_sysctl vm.watermark_boost_factor 0
set_sysctl vm.watermark_scale_factor 125
set_sysctl vm.max_map_count 1048576

if [[ -f /sys/kernel/mm/transparent_hugepage/enabled ]]; then
    echo madvise > /sys/kernel/mm/transparent_hugepage/enabled
fi
if [[ -f /sys/kernel/mm/transparent_hugepage/defrag ]]; then
    echo madvise > /sys/kernel/mm/transparent_hugepage/defrag
fi

log "Tuning scheduler and process limits..."
set_sysctl kernel.sched_autogroup_enabled 1
set_sysctl kernel.sched_cfs_bandwidth_slice_us 500
set_sysctl kernel.sched_child_runs_first 0
set_sysctl kernel.sched_migration_cost_ns 250000
set_sysctl kernel.sched_nr_migrate 8
set_sysctl kernel.timer_migration 0
set_sysctl kernel.sched_rt_runtime_us 980000
set_sysctl kernel.pid_max 4194304
set_sysctl fs.file-max 2097152
set_sysctl fs.inotify.max_user_watches 1048576
set_sysctl fs.inotify.max_user_instances 8192

log "Setting CPU governor to performance when available..."
AVAILABLE_GOVS=""
if [[ -f /sys/devices/system/cpu/cpu0/cpufreq/scaling_available_governors ]]; then
    AVAILABLE_GOVS=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_available_governors)
fi

for gov_path in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
    [[ -f "$gov_path" ]] || continue
    if echo "$AVAILABLE_GOVS" | grep -q performance; then
        echo performance > "$gov_path" 2>/dev/null || true
    fi
done

if [[ -d /sys/devices/system/cpu/amd_pstate ]]; then
    for epp in /sys/devices/system/cpu/cpu*/cpufreq/energy_performance_preference; do
        [[ -f "$epp" ]] && echo performance > "$epp" 2>/dev/null || true
    done
fi

[[ -f /sys/devices/system/cpu/cpufreq/boost ]] && echo 1 > /sys/devices/system/cpu/cpufreq/boost 2>/dev/null || true

ulimit -n 1048576 2>/dev/null || true

log "Done. This script only applies live tuning and does not reinstall or reset the server."
