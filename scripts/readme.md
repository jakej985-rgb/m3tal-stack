M3TAL Stack - Fresh Server Setup

This guide walks through preparing a fresh Linux Mint (Ubuntu Noble) installation before deploying the M3TAL Docker stack.

---

Prerequisites

- Linux Mint 22.x (Ubuntu 24.04 Noble)
- Internet connection
- Drives connected
- sudo privileges

---

1. Identify Your Drives

List all drives and partitions:

lsblk -f

Retrieve filesystem UUIDs:

sudo blkid

Example:

/dev/sda1: UUID="xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx" TYPE="ext4"
/dev/sdb1: UUID="yyyyyyyy-yyyy-yyyy-yyyy-yyyyyyyyyyyy" TYPE="ext4"

Copy the UUID values.

---

2. Create Mount Points

Create the directories used by the M3TAL stack.

sudo mkdir -p /mnt/config
sudo mkdir -p /mnt/downloads
sudo mkdir -p /mnt/disk1
sudo mkdir -p /mnt/disk2

---

3. Configure "/etc/fstab"

Edit:

sudo nano /etc/fstab

Use UUIDs instead of "/dev/sdX" device names.

Recommended mount options:

UUID=<DISK1_UUID> /mnt/disk1 ext4 defaults,nofail,x-systemd.automount,noatime 0 2
UUID=<DISK2_UUID> /mnt/disk2 ext4 defaults,nofail,x-systemd.automount,noatime 0 2
UUID=<CONFIG_UUID> /mnt/config ext4 defaults,nofail,x-systemd.automount,noatime 0 2
UUID=<DOWNLOADS_UUID> /mnt/downloads ext4 defaults,nofail,x-systemd.automount,noatime 0 2

Why these options?

Option| Purpose
defaults| Standard read/write mount options
nofail| Continue boot if a drive is unavailable
x-systemd.automount| Mount on first access to avoid Docker race conditions
noatime| Reduce unnecessary disk writes

«Avoid using "/dev/sdX" device names, especially if using SAS HBAs or multiple SATA drives, as device names can change between boots.»

---

4. Test Mounts

Apply the new configuration:

sudo mount -a

Verify:

df -h

or

mount | grep /mnt

Ensure all four mount points are mounted correctly.

---

5. Clone the Repository

cd ~

git clone https://github.com/jakej985-rgb/m3tal-stack.git docker

cd ~/docker

---

6. Run Bootstrap

sudo ./bootstrap.sh

The bootstrap script installs:

- Docker Engine
- Docker Compose
- Git
- Samba
- Docker repository
- Docker services
- Samba shares
- Permissions
- m3tal-stack

---

7. Reboot

sudo reboot

---

8. Configure Samba Password

After reboot:

sudo smbpasswd -a m3tal

---

9. Start the Stack

cd ~/docker

docker compose -f 1network-compose.yml up -d
docker compose -f 2routing-compose.yml up -d
docker compose -f media-compose.yml up -d
docker compose -f arr-compose.yml up -d

---

10. Access Samba Shares

From Windows:

\\<SERVER-IP>\disk1

\\<SERVER-IP>\disk2

Login with:

- Username: "m3tal"
- Password: (the one set with "smbpasswd")

---

Directory Layout

/mnt
├── config
├── downloads
├── disk1
└── disk2

---

Troubleshooting

Verify mounts

lsblk -f
df -h
mount | grep /mnt

Verify Docker

docker info
docker compose version

Verify Samba

systemctl status smbd
testparm

Verify repository

cd ~/docker
git pull

---

Following this guide ensures the server is configured consistently before deploying the M3TAL stack.