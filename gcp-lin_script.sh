#!/bin/bash
set -Eeuo pipefail

trap 'echo "ERROR: Script failed at line $LINENO" >&2' ERR

if [[ "$EUID" -ne 0 ]]; then
    echo "Run this script using sudo." >&2
    exit 1
fi

# Create administrator account
if ! id gcpadmin >/dev/null 2>&1; then
    useradd -m -s /bin/bash gcpadmin
fi
usermod -aG sudo gcpadmin

# Set administrator password (lab only)
printf '%s\n' 'gcpadmin:lab-password' | chpasswd

# Enable passwordless sudo
mkdir -p /etc/sudoers.d
sudo_tmp=$(mktemp /etc/sudoers.d/.gcpadmin.XXXXXX)
trap 'rm -f "$sudo_tmp"' EXIT
printf '%s\n' 'gcpadmin ALL=(ALL:ALL) NOPASSWD: ALL' > "$sudo_tmp"
chmod 440 "$sudo_tmp"
visudo -cf "$sudo_tmp"
install -o root -g root -m 440 "$sudo_tmp" /etc/sudoers.d/99-gcpadmin
visudo -c

# Configure SSH authentication
mkdir -p /etc/ssh/sshd_config.d /run/sshd
cat > /etc/ssh/sshd_config.d/00-00-local-password-auth.conf <<'SSHCONF'
PasswordAuthentication yes
KbdInteractiveAuthentication no
PubkeyAuthentication yes
PermitRootLogin no
UsePAM yes
SSHCONF
chmod 644 /etc/ssh/sshd_config.d/00-00-local-password-auth.conf

# Validate and reload SSH
/usr/sbin/sshd -t
systemctl reload-or-restart ssh.service

# Verify configuration
printf '\nHostname: '
hostname
printf '\nAdministrator account:\n'
id gcpadmin
printf '\nPasswordless sudo verification:\n'
runuser -u gcpadmin -- sudo -n whoami
printf '\nEffective SSH authentication settings:\n'
/usr/sbin/sshd -T | grep -E '^(passwordauthentication|kbdinteractiveauthentication|pubkeyauthentication|permitrootlogin|usepam) '
printf '\nSTARTUP SCRIPT COMPLETED SUCCESSFULLY\n'
