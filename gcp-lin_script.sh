#!/bin/bash
set -euo pipefail

# Report the line number if a command fails
trap 'echo "ERROR: Script failed at line $LINENO" >&2' ERR

# Run as root
if [[ "$EUID" -ne 0 ]]; then
    echo "Run this script as root: sudo bash startup.sh" >&2
    exit 1
fi

# Create the administrator account if it does not exist
if ! id gcpadmin >/dev/null 2>&1; then
    useradd -m -s /bin/bash gcpadmin
fi

usermod -aG sudo gcpadmin

# This resets the password each time the script runs
printf '%s\n' 'gcpadmin:lab-password' | chpasswd

# Enable SSH password authentication
mkdir -p /etc/ssh/sshd_config.d

cat > /etc/ssh/sshd_config.d/00-00-local-password-auth.conf <<'EOF'
PasswordAuthentication yes
KbdInteractiveAuthentication no
UsePAM yes
EOF

chmod 644 /etc/ssh/sshd_config.d/00-00-local-password-auth.conf

# Validate SSH configuration before reloading
/usr/sbin/sshd -t
systemctl reload-or-restart ssh.service

# Show the resulting configuration in startup logs
printf '\nHostname: '
hostname

printf '\nAdministrator account:\n'
id gcpadmin

printf '\nEffective SSH authentication settings:\n'
/usr/sbin/sshd -T |
    grep -E '^(passwordauthentication|kbdinteractiveauthentication|usepam) '