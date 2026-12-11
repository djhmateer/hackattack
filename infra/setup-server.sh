#!/bin/sh

# Sets up the Hack Attack VM on Ubuntu 26.04
# Run by infra.sh via az vm run-command (runs as root)
#
# Stack: the network test (FastAPI, uvicorn on 127.0.0.1:8000), nginx in front.
# The cert is requested by hand once DNS points here (infra.sh prints the command).

set -x

domain=game.example.com

# daily unattended security upgrades
cat <<EOT > /etc/apt/apt.conf.d/20auto-upgrades
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Download-Upgradeable-Packages "1";
APT::Periodic::AutocleanInterval "7";
APT::Periodic::Unattended-Upgrade "1";
EOT

apt-get update -y
DEBIAN_FRONTEND=noninteractive apt-get upgrade -y
DEBIAN_FRONTEND=noninteractive apt-get install -y nginx ufw git curl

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

# nginx - port 80 here, then certbot adds 443 and the redirect once DNS points here
# websockets need the Upgrade and Connection headers passed through;
# SSE needs buffering off; both need a long read timeout so idle connections stay open
cat <<EOT > /etc/nginx/sites-available/default
map \$http_upgrade \$connection_upgrade {
    default upgrade;
    ''      close;
}

server {
    listen 80 default_server;
    server_name ${domain} *.cloudapp.azure.com;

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
