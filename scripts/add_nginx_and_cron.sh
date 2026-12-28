#!/bin/bash
# Run as root on a server that already runs shop-demo: puts nginx in front and adds the scheduled jobs.
# If the shop does not answer through nginx, the old setup is put back.
set -euo pipefail
cd /opt/shop-demo
UNIT=/etc/systemd/system/shop.service
SITE=/etc/nginx/conf.d/shop.conf
BACKUP=$(mktemp)
cp "$UNIT" "$BACKUP"

undo() {
    echo "failed: putting the old setup back" >&2
    systemctl disable --now nginx || true
    rm -f "$SITE" /etc/cron.d/shop
    cp "$BACKUP" "$UNIT"
    systemctl daemon-reload
    systemctl restart shop
}
trap undo ERR

dnf install -y nginx cronie
cp deploy/nginx-shop.conf "$SITE"
nginx -t
sed -i 's/^Environment=SHOP_PORT=.*/Environment=SHOP_PORT=8001/' "$UNIT"
systemctl daemon-reload
systemctl restart shop
systemctl enable nginx
systemctl restart nginx
install -m 644 deploy/shop.cron /etc/cron.d/shop
systemctl enable --now crond
curl -fsS --retry 15 --retry-delay 1 --retry-all-errors http://127.0.0.1:8000/health
curl -fsSI -X GET http://127.0.0.1:8000/health | grep -i '^x-served-by: nginx'
trap - ERR
echo "shop runs behind nginx, with scheduled jobs"
