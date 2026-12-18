#!/bin/bash
set -e

# Dùng chung một mật khẩu cho cả RDP và SSH
PASS="${SSH_PASS:-${RDP_PASS:-arch}}"
echo "arch:${PASS}" | chpasswd
echo "Password for user 'arch' has been set (length=${#PASS})"

# Khởi động xrdp
xrdp-sesman --nodaemon &
sleep 1
xrdp --nodaemon &

# Khởi động SSH
/usr/bin/sshd &

# Khởi động HTTP server
cd /var/www
python3 /proxy.py &
sleep 2

# Mở 3 tunnel cloudflared
cloudflared tunnel --url tcp://localhost:3389 --no-autoupdate > /tmp/cf-rdp.log 2>&1 &
cloudflared tunnel --url tcp://localhost:22 --no-autoupdate > /tmp/cf-ssh.log 2>&1 &
cloudflared tunnel --url http://localhost:8080 --no-autoupdate > /tmp/cf-proxy.log 2>&1 &

extract_cf_url() {
    local file="$1"
    for i in $(seq 1 60); do
        local u
        u=$(grep -oE 'https://[a-zA-Z0-9-]+\.trycloudflare\.com' "$file" | head -1)
        if [ -n "$u" ]; then
            echo "$u"
            return 0
        fi
        sleep 1
    done
    echo ""
}

RDP_URL=$(extract_cf_url /tmp/cf-rdp.log)
SSH_URL=$(extract_cf_url /tmp/cf-ssh.log)
PROXY_URL=$(extract_cf_url /tmp/cf-proxy.log)

echo "=== CONNECTION INFO ==="
echo "RDP_URL=${RDP_URL}"
echo "SSH_URL=${SSH_URL}"
echo "PROXY_URL=${PROXY_URL}"
echo "USER=arch"
echo "PASS=${PASS}"
echo "ENDPOINTS_READY"

tail -f /dev/null
