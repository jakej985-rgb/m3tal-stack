#!/usr/bin/env bash
set -e

#############################################
# M3TAL Server Bootstrap Script
# Linux Mint 22.x (Ubuntu 24.04 Noble)
#############################################

USER_NAME="${SUDO_USER:-$USER}"
HOME_DIR=$(eval echo "~$USER_NAME")

echo "=========================================="
echo " M3TAL Server Bootstrap"
echo "=========================================="

#############################################
# Update System
#############################################

echo
echo "== Updating system =="

apt update
apt upgrade -y

#############################################
# Install Dependencies
#############################################

echo
echo "== Installing dependencies =="

apt install -y \
    git \
    curl \
    ca-certificates \
    gnupg \
    samba

#############################################
# Install Docker Repository
#############################################

echo
echo "== Configuring Docker repository =="

install -m 0755 -d /etc/apt/keyrings

rm -f /etc/apt/keyrings/docker.gpg

curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
| gpg --dearmor \
| tee /etc/apt/keyrings/docker.gpg >/dev/null

chmod a+r /etc/apt/keyrings/docker.gpg

cat >/etc/apt/sources.list.d/docker.list <<EOF
deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu noble stable
EOF

apt update

#############################################
# Install Docker
#############################################

echo
echo "== Installing Docker =="

apt install -y \
    docker-ce \
    docker-ce-cli \
    containerd.io \
    docker-buildx-plugin \
    docker-compose-plugin

systemctl enable docker
systemctl start docker

usermod -aG docker "$USER_NAME"

#############################################
# Clone or Update m3tal-stack
#############################################

echo
echo "== Cloning m3tal-stack =="

if [ ! -d "$HOME_DIR/docker/.git" ]; then
    rm -rf "$HOME_DIR/docker"
    git clone https://github.com/jakej985-rgb/m3tal-stack.git "$HOME_DIR/docker"
else
    git -C "$HOME_DIR/docker" pull
fi

#############################################
# Permissions
#############################################

echo
echo "== Setting permissions =="

chown -R "$USER_NAME":"$USER_NAME" /mnt || true
chmod -R 775 /mnt || true

if id jellyfin >/dev/null 2>&1; then
    usermod -aG "$USER_NAME" jellyfin
fi

#############################################
# Samba Configuration
#############################################

echo
echo "== Configuring Samba =="

cp /etc/samba/smb.conf /etc/samba/smb.conf.bak.$(date +%F)

grep -q "\[disk1\]" /etc/samba/smb.conf || cat >> /etc/samba/smb.conf <<EOF

[disk1]
   path = /mnt/disk1
   browseable = yes
   read only = no
   guest ok = yes
   force user = $USER_NAME
   create mask = 0775
   directory mask = 0775

[disk2]
   path = /mnt/disk2
   browseable = yes
   read only = no
   guest ok = yes
   force user = $USER_NAME
   create mask = 0775
   directory mask = 0775

EOF

systemctl enable smbd
systemctl restart smbd

#############################################
# Status
#############################################

echo
echo "== Docker Version =="

docker --version
docker compose version

echo
echo "== Docker Service =="

systemctl --no-pager --lines=3 status docker

echo
echo "== Samba Service =="

systemctl --no-pager --lines=3 status smbd

#############################################
# Finished
#############################################

echo
echo "=========================================="
echo " Bootstrap Complete!"
echo "=========================================="
echo
echo "Next steps:"
echo
echo "1. Log out and back in (or reboot)"
echo "   so Docker group permissions apply."
echo
echo "2. Set your Samba password:"
echo
echo "   sudo smbpasswd -a $USER_NAME"
echo
echo "3. Start your Docker stack:"
echo
echo "   cd ~/docker"
echo "   docker compose -f 1network-compose.yml up -d"
echo "   docker compose -f 2routing-compose.yml up -d"
echo "   docker compose -f media-compose.yml up -d"
echo "   docker compose -f arr-compose.yml up -d"
echo
echo "4. Access your shares:"
echo
echo "   \\\\$HOSTNAME\\disk1"
echo "   \\\\$HOSTNAME\\disk2"
echo
echo "=========================================="