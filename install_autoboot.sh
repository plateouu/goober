#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "[!] Run as root: sudo bash $0"
    exit 1
fi

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
RUNNER="/usr/local/bin/goober-boot-runner.sh"
SERVICE="/etc/systemd/system/goober-boot.service"

install -m 755 "$REPO_DIR/donutsmp.sh" /usr/local/bin/goober-donutsmp.sh
install -m 755 "$REPO_DIR/tcptune.sh" /usr/local/bin/goober-tcptune.sh
install -m 755 "$REPO_DIR/run_p2.sh" /usr/local/bin/goober-run_p2.sh

cat > "$RUNNER" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

/usr/local/bin/goober-donutsmp.sh
/usr/local/bin/goober-tcptune.sh

if command -v scx_p2dq >/dev/null 2>&1; then
    /usr/local/bin/goober-run_p2.sh || true
else
    echo "[!] scx_p2dq not installed; skipping run_p2.sh"
fi
EOF
chmod 755 "$RUNNER"

cat > "$SERVICE" <<EOF
[Unit]
Description=Goober safe runtime tuning at boot
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=$RUNNER
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable goober-boot.service

echo "[+] Installed goober-boot.service"
echo "[+] Start now with: sudo systemctl start goober-boot.service"
echo "[+] Check status with: sudo systemctl status goober-boot.service"
