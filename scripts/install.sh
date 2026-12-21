#!/bin/bash
# Run as root on Amazon Linux 2023: installs the app to /opt/shop-demo as a systemd service.
set -euo pipefail
dnf install -y git python3.11
rm -rf /opt/shop-demo
git clone https://github.com/EmmanuellDev/shop-demo.git /opt/shop-demo
python3.11 -m venv /opt/shop-demo/.venv
/opt/shop-demo/.venv/bin/pip install -r /opt/shop-demo/requirements.txt
chown -R ec2-user:ec2-user /opt/shop-demo
cp /opt/shop-demo/deploy/shop.service /etc/systemd/system/shop.service
systemctl daemon-reload
systemctl enable --now shop
