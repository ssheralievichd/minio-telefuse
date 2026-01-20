# MinioTeleFuse

S3-compatible object storage backed by Telegram. This project combines [TelegramFUSE](https://github.com/ssheralievichd/TelegramFUSE) with [MinIO](https://min.io/) to provide S3 protocol access to files stored in Telegram.

## Architecture

```
┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐
│   S3 Clients    │────▶│     MinIO       │────▶│  TelegramFUSE   │
│  (aws cli, etc) │     │   (S3 API)      │     │  (FUSE mount)   │
└─────────────────┘     └─────────────────┘     └────────┬────────┘
                                                         │
                                                         ▼
                                                ┌─────────────────┐
                                                │    Telegram     │
                                                │   (Storage)     │
                                                └─────────────────┘
```

## Prerequisites

- Linux (TelegramFUSE requires FUSE3)
- Python 3.10+
- Docker and Docker Compose
- Telegram account with API credentials

## Quick Start

### 1. Clone and Setup

```bash
git clone <this-repo>
cd MinioTeleFuse
./scripts/setup.sh
```

### 2. Configure Telegram Credentials

Get your API credentials from [https://my.telegram.org/apps](https://my.telegram.org/apps) and edit `.env`:

```bash
APP_ID=your_app_id
APP_HASH=your_app_hash
CHANNEL_LINK=https://t.me/your_channel
SESSION_NAME=minio-telegram-session
```

### 3. Start Services

```bash
./scripts/start.sh
```

On first run, TelegramFUSE will prompt for Telegram authentication (phone number and code).

### 4. Access MinIO

- **Console**: http://localhost:9001
- **API**: http://localhost:9000

Default credentials:
- Username: `minioadmin`
- Password: `minioadmin123`

## Usage with S3 Clients

### AWS CLI

```bash
# Configure
aws configure set aws_access_key_id minioadmin
aws configure set aws_secret_access_key minioadmin123

# Create bucket
aws --endpoint-url http://localhost:9000 s3 mb s3://my-bucket

# Upload file
aws --endpoint-url http://localhost:9000 s3 cp file.txt s3://my-bucket/

# List files
aws --endpoint-url http://localhost:9000 s3 ls s3://my-bucket/
```

### Python (boto3)

```python
import boto3

s3 = boto3.client(
    's3',
    endpoint_url='http://localhost:9000',
    aws_access_key_id='minioadmin',
    aws_secret_access_key='minioadmin123'
)

# Create bucket
s3.create_bucket(Bucket='my-bucket')

# Upload file
s3.upload_file('file.txt', 'my-bucket', 'file.txt')
```

## Scripts

| Script | Description |
|--------|-------------|
| `./scripts/setup.sh` | Install dependencies and configure |
| `./scripts/start.sh` | Start TelegramFUSE and MinIO |
| `./scripts/stop.sh` | Stop all services |

## Configuration

Edit `.env` to customize:

| Variable | Description | Default |
|----------|-------------|---------|
| `APP_ID` | Telegram API ID | - |
| `APP_HASH` | Telegram API Hash | - |
| `CHANNEL_LINK` | Telegram channel URL | - |
| `SESSION_NAME` | Telegram session name | `minio-telegram-session` |
| `MINIO_ROOT_USER` | MinIO admin username | `minioadmin` |
| `MINIO_ROOT_PASSWORD` | MinIO admin password | `minioadmin123` |
| `MINIO_API_PORT` | MinIO S3 API port | `9000` |
| `MINIO_CONSOLE_PORT` | MinIO console port | `9001` |
| `TELEGRAM_MOUNT_PATH` | FUSE mount path | `./mnt/telegram-fuse` |

## Limitations

- Linux only (FUSE3 requirement)
- Large files (>3GB) may cause memory issues
- Not recommended for critical data storage
- Performance depends on Telegram API rate limits

## Troubleshooting

### FUSE mount fails
Ensure `user_allow_other` is enabled in `/etc/fuse.conf`.

### Telegram authentication issues
Delete the session file and restart:
```bash
rm telegram_fuse/Telegram/*.session
./scripts/start.sh
```

### MinIO can't access mount
Ensure TelegramFUSE is fully mounted before MinIO starts. Check with:
```bash
mountpoint ./mnt/telegram-fuse
```

## License

This project combines:
- TelegramFUSE: See telegram_fuse/LICENSE
- MinIO: Apache 2.0
