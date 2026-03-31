#!/bin/bash

set -e

echo "===== User Setup Script ====="

# ===== INPUT =====
read -p "Enter username: " USERNAME

# Validate username
if id "$USERNAME" &>/dev/null; then
    echo "❌ User already exists"
    exit 1
fi

echo "Choose authentication method:"
echo "1) Password"
echo "2) SSH Key"
echo "3) Both"
read -p "Enter option (1/2/3): " AUTH_OPTION

# ===== CREATE USER =====
useradd -m -s /bin/bash "$USERNAME"
usermod -aG sudo "$USERNAME"

HOME_DIR="/home/$USERNAME"
SSH_DIR="$HOME_DIR/.ssh"

# ===== PASSWORD SETUP =====
if [[ "$AUTH_OPTION" == "1" || "$AUTH_OPTION" == "3" ]]; then
    while true; do
        read -s -p "Enter password: " PASSWORD
        echo
        read -s -p "Confirm password: " PASSWORD_CONFIRM
        echo

        if [[ "$PASSWORD" != "$PASSWORD_CONFIRM" ]]; then
            echo "❌ Passwords do not match. Try again."
        else
            break
        fi
    done

    echo "$USERNAME:$PASSWORD" | chpasswd
    echo "✅ Password set"

    # Enable password auth
    sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config
fi

# ===== SSH KEY SETUP =====
if [[ "$AUTH_OPTION" == "2" || "$AUTH_OPTION" == "3" ]]; then
    read -p "Paste SSH public key: " SSH_KEY

    mkdir -p "$SSH_DIR"
    echo "$SSH_KEY" > "$SSH_DIR/authorized_keys"

    chmod 700 "$SSH_DIR"
    chmod 600 "$SSH_DIR/authorized_keys"
    chown -R "$USERNAME:$USERNAME" "$SSH_DIR"

    echo "✅ SSH key added"

    # Enable pubkey auth
    sed -i 's/^#\?PubkeyAuthentication.*/PubkeyAuthentication yes/' /etc/ssh/sshd_config
fi

# ===== HARDENING (OPTIONAL BUT SMART) =====
if [[ "$AUTH_OPTION" == "2" ]]; then
    # Disable password login if only SSH key is chosen
    sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config
    echo "🔒 Password login disabled (SSH key only)"
fi

# ===== RESTART SSH =====
systemctl restart ssh || systemctl restart sshd

echo "🎉 User $USERNAME created successfully!"
