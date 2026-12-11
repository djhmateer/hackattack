#!/bin/sh

# Sets up the Hack Attack VM on Ubuntu 26.04
# Run by infra.sh via az vm run-command (runs as root)
# $1 is the VM's Azure name, e.g. hackattack123.westeurope.cloudapp.azure.com
#
# Stack: the network test (FastAPI, uvicorn on 127.0.0.1:8000), nginx in front, Let's Encrypt cert.

set -x

domain=$1

# 1GB swap - the VM has only 0.5GB of memory, not enough for apt upgrade and snap on their own
fallocate -l 1G /swapfile
chmod 600 /swapfile
mkswap /swapfile
swapon /swapfile
echo '/swapfile none swap sw 0 0' >> /etc/fstab

# daily unattended security upgrades
cat <<EOT > /etc/apt/apt.conf.d/20auto-upgrades
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Download-Upgradeable-Packages "1";
APT::Periodic::AutocleanInterval "7";
APT::Periodic::Unattended-Upgrade "1";
EOT

# a fresh VM runs its own apt jobs at first boot, so wait up to 5 minutes for the lock instead of failing
apt-get -o DPkg::Lock::Timeout=300 update -y
DEBIAN_FRONTEND=noninteractive apt-get -o DPkg::Lock::Timeout=300 upgrade -y
DEBIAN_FRONTEND=noninteractive apt-get -o DPkg::Lock::Timeout=300 install -y nginx ufw git curl

# fail if nginx is older than the nginx2root fix (USN-9159-1) for 26.04
nginx_version=$(dpkg-query -W -f='${Version}' nginx)
if ! dpkg --compare-versions "$nginx_version" ge 1.28.3-2ubuntu1.13; then
  echo "nginx $nginx_version is not patched for nginx2root - stopping"
  exit 1
fi

# certbot from snap with the nginx plugin (HTTP-01) - its systemd timer renews the cert
snap wait system seed.loaded
snap install --classic certbot
ln -sf /snap/bin/certbot /usr/bin/certbot

# run-command's working directory isn't readable by dave, so run dave's steps from his home
cd /home/dave

# public repo, so no token needed
sudo -u dave -H git clone https://github.com/djhmateer/hackattack.git /home/dave/hackattack

# uv for dave, then the network test's dependencies (uv fetches Python 3.12 from .python-version)
sudo -u dave -H sh -c 'curl -LsSf https://astral.sh/uv/install.sh | sh'
sudo -u dave -H sh -c 'cd /home/dave/hackattack/nettest && /home/dave/.local/bin/uv sync'

cat <<'EOT' > /etc/systemd/system/hackattack-nettest.service
[Unit]
Description=Hack Attack network test
After=network.target

[Service]
User=dave
WorkingDirectory=/home/dave/hackattack/nettest
ExecStart=/home/dave/.local/bin/uv run uvicorn server:app --host 127.0.0.1 --port 8000
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOT

systemctl daemon-reload
systemctl enable --now hackattack-nettest

# nginx - port 80 here, then certbot adds 443 and the http->https redirect
# websockets need the Upgrade and Connection headers passed through;
# SSE needs buffering off; both need a long read timeout so idle connections stay open
cat <<EOT > /etc/nginx/sites-available/default
map \$http_upgrade \$connection_upgrade {
    default upgrade;
    ''      close;
}

server {
    listen 80 default_server;
    server_name ${domain};

    location / {
        proxy_pass http://127.0.0.1:8000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection \$connection_upgrade;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_buffering off;
        proxy_read_timeout 1h;
    }
}
EOT
nginx -t
systemctl reload nginx

ufw allow 22/tcp
ufw allow 80/tcp
ufw allow 443/tcp
ufw --force enable

# HTTP-01 challenge on port 80 - the Azure name resolves as soon as the public IP exists
certbot --nginx --non-interactive --agree-tos --register-unsafely-without-email --redirect -d ${domain}
