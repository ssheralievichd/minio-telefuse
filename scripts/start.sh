#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

# Load environment variables
if [ -f "$PROJECT_ROOT/.env" ]; then
    set -a
    source "$PROJECT_ROOT/.env"
    set +a
else
    echo "Error: .env file not found. Run ./scripts/setup.sh first"
    exit 1
fi

# Default mount path
MOUNT_PATH="${TELEGRAM_MOUNT_PATH:-$PROJECT_ROOT/mnt/telegram-fuse}"

echo "=== Starting MinioTeleFuse ==="

# Check if TelegramFUSE is already mounted
check_mounted() {
    if mountpoint -q "$MOUNT_PATH" 2>/dev/null; then
        return 0
    fi
    return 1
}

# Start TelegramFUSE
start_telegram_fuse() {
    echo "[1/2] Starting TelegramFUSE..."

    # Create mount directory if not exists
    mkdir -p "$MOUNT_PATH"

    if check_mounted; then
        echo "TelegramFUSE is already mounted at $MOUNT_PATH"
        return 0
    fi

    # Activate virtual environment
    source "$PROJECT_ROOT/venv/bin/activate"

    # Copy .env to telegram_fuse directory
    cp "$PROJECT_ROOT/.env" "$PROJECT_ROOT/telegram_fuse/Telegram/.env"

    # Start TelegramFUSE in background
    cd "$PROJECT_ROOT/telegram_fuse/Telegram"

    echo "Starting TelegramFUSE filesystem..."
    echo "Note: On first run, you will need to authenticate with Telegram"

    python main.py "$MOUNT_PATH" &
    FUSE_PID=$!

    # Save PID for stop script
    echo $FUSE_PID > "$PROJECT_ROOT/.telegram_fuse.pid"

    # Wait for mount
    echo "Waiting for TelegramFUSE to mount..."
    for i in {1..30}; do
        if check_mounted; then
            echo "TelegramFUSE mounted successfully!"
            return 0
        fi
        sleep 1
    done

    echo "Warning: TelegramFUSE may not have mounted yet. Check logs."
    return 0
}

# Start MinIO
start_minio() {
    echo "[2/2] Starting MinIO..."

    cd "$PROJECT_ROOT"

    # Ensure mount path is exported for docker-compose
    export TELEGRAM_MOUNT_PATH="$MOUNT_PATH"

    docker-compose up -d

    echo ""
    echo "MinIO started!"
    echo "  API:     http://localhost:${MINIO_API_PORT:-9000}"
    echo "  Console: http://localhost:${MINIO_CONSOLE_PORT:-9001}"
    echo ""
    echo "Login credentials:"
    echo "  Username: ${MINIO_ROOT_USER:-minioadmin}"
    echo "  Password: ${MINIO_ROOT_PASSWORD:-minioadmin123}"
}

# Main
main() {
    start_telegram_fuse
    start_minio

    echo ""
    echo "=== MinioTeleFuse Started ==="
    echo ""
    echo "Your S3-compatible storage backed by Telegram is now running!"
    echo "Use any S3 client to connect to http://localhost:${MINIO_API_PORT:-9000}"
    echo ""
    echo "To stop: ./scripts/stop.sh"
}

main "$@"
