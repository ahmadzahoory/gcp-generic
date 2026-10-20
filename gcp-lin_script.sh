#!/bin/bash
set -euo pipefail

# Create the administrator account if it does not exist
if ! id gcpadmin >/dev/null 2>&1; then
    useradd -m -s /bin/bash gcpadmin
fi

usermod -aG sudo gcpadmin

# This resets the password on every boot
printf '%s\n' 'gcpadmin:lab-password' | chpasswd

# Enable SSH password authentication
# Ubuntu reads these files in alphabetical order.
mkdir -p /etc/ssh/sshd_config.d

cat > /etc/ssh/sshd_config.d/00-local-password-auth.conf <<'EOF'
PasswordAuthentication yes
KbdInteractiveAuthentication no
EOF

# Validate SSH configuration before reloading
/usr/sbin/sshd -t
systemctl reload-or-restart ssh

# Show the resulting configuration in startup logs
printf '\nHostname: '
hostname

printf '\nEffective SSH authentication settings:\n'
/usr/sbin/sshd -T |
    grep -E '^(passwordauthentication|kbdinteractiveauthentication) '