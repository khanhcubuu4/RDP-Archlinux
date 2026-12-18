#!/bin/bash
set -e

# Đổi password nếu có secret
if [ -n "$RDP_PASS" ]; then
    echo "arch:${RDP_PASS}" | chpasswd
fi
if [ -n "$SSH_PASS" ]; then
    echo "arch:${SSH_PASS}" | chpasswd
fi

# Khởi động xrdp
xrdp-sesman --nodaemon &
sleep 1
xrdp --nodaemon &

# Khởi động SSH
/usr/bin/sshd &

# Khởi động HTTP server cho index.html + proxy
cd /var/www
python3 /proxy.py &
sleep 2

# Mở 3 tunnel bore
bore local 3389 --to bore.pub > /tmp/bore-rdp.log 2>&1 &
bore local 22 --to bore.pub > /tmp/bore-ssh.log 2>&1 &
bore local 8080 --to bore.pub > /tmp/bore-proxy.log 2>&1 &

sleep 10

RDP_PORT=$(grep -oP 'listening at bore\.pub:\K\d+' /tmp/bore-rdp.log | tail -1)
SSH_PORT=$(grep -oP 'listening at bore\.pub:\K\d+' /tmp/bore-ssh.log | tail -1)
PROXY_PORT=$(grep -oP 'listening at bore\.pub:\K\d+' /tmp/bore-proxy.log | tail -1)

echo "========================================"
echo "RDP:   bore.pub:${RDP_PORT}  user=arch  pass=${RDP_PASS:-arch}"
echo "SSH:   bore.pub:${SSH_PORT}  user=arch  pass=${SSH_PASS:-arch}"
echo "PROXY: bore.pub:${PROXY_PORT}"
echo "========================================"
echo "ENDPOINTS_READY"

# Giữ container sống
tail -f /dev/null
