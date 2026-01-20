#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

# Load environment variables
if [ -f "$PROJECT_ROOT/.env" ]; then
    set -a
    source "$PROJECT_ROOT/.env"
    set +a
fi

MOUNT_PATH="${TELEGRAM_MOUNT_PATH:-$PROJECT_ROOT/mnt/telegram-fuse}"

echo "=== Stopping MinioTeleFuse ==="

# Stop MinIO
stop_minio() {
    echo "[1/2] Stopping MinIO..."
    cd "$PROJECT_ROOT"
    docker-compose down || true
    echo "MinIO stopped"
}

# Stop TelegramFUSE
stop_telegram_fuse() {
    echo "[2/2] Stopping TelegramFUSE..."

    # Kill by PID file
    if [ -f "$PROJECT_ROOT/.telegram_fuse.pid" ]; then
        PID=$(cat "$PROJECT_ROOT/.telegram_fuse.pid")
        if kill -0 "$PID" 2>/dev/null; then
            kill "$PID"
            echo "Sent stop signal to TelegramFUSE (PID: $PID)"
        fi
        rm -f "$PROJECT_ROOT/.telegram_fuse.pid"
    fi

    # Unmount if still mounted
    if mountpoint -q "$MOUNT_PATH" 2>/dev/null; then
        echo "Unmounting $MOUNT_PATH..."
        fusermount3 -u "$MOUNT_PATH" || fusermount -u "$MOUNT_PATH" || sudo umount "$MOUNT_PATH"
    fi

    echo "TelegramFUSE stopped"
}

# Main
main() {
    stop_minio
    stop_telegram_fuse

    echo ""
    echo "=== MinioTeleFuse Stopped ==="
}

main "$@"
