#!/bin/bash
set -e

if [ -n "$RDP_PASS" ]; then
    echo "arch:${RDP_PASS}" | chpasswd
fi
if [ -n "$SSH_PASS" ]; then
    echo "arch:${SSH_PASS}" | chpasswd
fi

xrdp-sesman --nodaemon &
sleep 1
xrdp --nodaemon &
/usr/bin/sshd &

cd /var/www
python3 /proxy.py &
sleep 2

bore local 3389 --to bore.pub > /tmp/bore-rdp.log 2>&1 &
bore local 22 --to bore.pub > /tmp/bore-ssh.log 2>&1 &
bore local 8080 --to bore.pub > /tmp/bore-proxy.log 2>&1 &

extract_port() {
    local file="$1"
    for i in $(seq 1 40); do
        # bore in "Listening on bore.pub:XXXXX" hoặc "listening at bore.pub:XXXXX"
        local p
        p=$(grep -iE 'listen(ing)? (on|at) bore\.pub:[0-9]+' "$file" \
            | grep -oiE 'bore\.pub:[0-9]+' | tail -1 | cut -d: -f2)
        if [ -n "$p" ]; then
            echo "$p"
            return 0
        fi
        sleep 1
    done
    echo ""
}

RDP_PORT=$(extract_port /tmp/bore-rdp.log)
SSH_PORT=$(extract_port /tmp/bore-ssh.log)
PROXY_PORT=$(extract_port /tmp/bore-proxy.log)

echo "========================================"
echo "RDP:   bore.pub:${RDP_PORT}  user=arch  pass=${RDP_PASS:-arch}"
echo "SSH:   bore.pub:${SSH_PORT}  user=arch  pass=${SSH_PASS:-arch}"
echo "PROXY: bore.pub:${PROXY_PORT}"
echo "========================================"
echo "--- raw bore logs ---"
cat /tmp/bore-rdp.log
cat /tmp/bore-ssh.log
cat /tmp/bore-proxy.log
echo "ENDPOINTS_READY"

tail -f /dev/null
