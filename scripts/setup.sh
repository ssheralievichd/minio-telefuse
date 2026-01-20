#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

echo "=== MinioTeleFuse Setup ==="

# Check if running as root for system dependencies
check_root() {
    if [ "$EUID" -ne 0 ]; then
        echo "Note: Some commands may require sudo privileges"
    fi
}

# Install system dependencies
install_system_deps() {
    echo "[1/5] Installing system dependencies..."

    if command -v apt-get &> /dev/null; then
        sudo apt-get update
        sudo apt-get install -y python3 python3-pip python3-venv \
            fuse3 libfuse3-dev libglib2.0-dev pkg-config \
            meson cmake docker.io docker-compose
    elif command -v pacman &> /dev/null; then
        sudo pacman -Syu --noconfirm python python-pip \
            fuse3 glib2 pkgconf meson cmake docker docker-compose
    elif command -v dnf &> /dev/null; then
        sudo dnf install -y python3 python3-pip \
            fuse3 fuse3-devel glib2-devel pkgconf \
            meson cmake docker docker-compose
    else
        echo "Warning: Unknown package manager. Please install dependencies manually:"
        echo "  - python3, python3-pip, python3-venv"
        echo "  - fuse3, libfuse3-dev"
        echo "  - meson, cmake"
        echo "  - docker, docker-compose"
    fi
}

# Configure FUSE
configure_fuse() {
    echo "[2/5] Configuring FUSE..."

    FUSE_CONF="/etc/fuse.conf"
    if [ -f "$FUSE_CONF" ]; then
        if ! grep -q "^user_allow_other" "$FUSE_CONF"; then
            echo "Enabling user_allow_other in $FUSE_CONF"
            sudo sed -i 's/#user_allow_other/user_allow_other/' "$FUSE_CONF"
            if ! grep -q "^user_allow_other" "$FUSE_CONF"; then
                echo "user_allow_other" | sudo tee -a "$FUSE_CONF"
            fi
        else
            echo "user_allow_other already enabled"
        fi
    else
        echo "Creating $FUSE_CONF with user_allow_other"
        echo "user_allow_other" | sudo tee "$FUSE_CONF"
    fi
}

# Create Python virtual environment
setup_venv() {
    echo "[3/5] Setting up Python virtual environment..."

    VENV_PATH="$PROJECT_ROOT/venv"

    if [ ! -d "$VENV_PATH" ]; then
        python3 -m venv "$VENV_PATH"
    fi

    source "$VENV_PATH/bin/activate"
    pip install --upgrade pip
    pip install -r "$PROJECT_ROOT/telegram_fuse/requirements.txt"

    echo "Virtual environment created at: $VENV_PATH"
}

# Create mount directory
create_mount_dir() {
    echo "[4/5] Creating mount directory..."

    MOUNT_PATH="${TELEGRAM_MOUNT_PATH:-$PROJECT_ROOT/mnt/telegram-fuse}"
    mkdir -p "$MOUNT_PATH"
    echo "Mount directory created at: $MOUNT_PATH"
}

# Setup environment file
setup_env() {
    echo "[5/5] Setting up environment file..."

    if [ ! -f "$PROJECT_ROOT/.env" ]; then
        cp "$PROJECT_ROOT/.env.example" "$PROJECT_ROOT/.env"
        echo "Created .env file from .env.example"
        echo ""
        echo "IMPORTANT: Please edit .env and add your Telegram credentials:"
        echo "  - APP_ID: Get from https://my.telegram.org/apps"
        echo "  - APP_HASH: Get from https://my.telegram.org/apps"
        echo "  - CHANNEL_LINK: Your Telegram channel link"
        echo ""
    else
        echo ".env file already exists"
    fi
}

# Main
main() {
    check_root
    install_system_deps
    configure_fuse
    setup_venv
    create_mount_dir
    setup_env

    echo ""
    echo "=== Setup Complete ==="
    echo ""
    echo "Next steps:"
    echo "1. Edit .env with your Telegram credentials"
    echo "2. Run: ./scripts/start.sh"
    echo ""
}

main "$@"
