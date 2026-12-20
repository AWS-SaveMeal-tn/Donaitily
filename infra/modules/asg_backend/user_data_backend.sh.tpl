#!/bin/bash
set -euo pipefail

echo "=== Donatily Backend Setup Starting ==="

# 1. Update & Install dependencies + CloudWatch Agent + PostgreSQL client (pg_dump)
dnf -y update || true
dnf -y install python3.11 python3.11-pip git amazon-cloudwatch-agent
dnf -y install postgresql16 || dnf -y install postgresql15 || true

# 2. Fetch secrets securely from AWS SSM Parameter Store (zero secret in user_data/Git)
RDS_PASSWORD=$(aws ssm get-parameter --name "${ssm_db_password_param}" --with-decryption --query "Parameter.Value" --output text --region "${aws_region}")
DJANGO_SECRET_KEY=$(aws ssm get-parameter --name "${ssm_secret_key_param}" --with-decryption --query "Parameter.Value" --output text --region "${aws_region}")
SMTP_PASSWORD=""
if [ "${email_notifications_enabled}" = "true" ]; then
  SMTP_PASSWORD=$(aws ssm get-parameter --name "${ssm_smtp_password_param}" --with-decryption --query "Parameter.Value" --output text --region "${aws_region}")
  SMTP_PASSWORD=$(printf '%s' "$SMTP_PASSWORD" | tr -d '[:space:]')
fi

# 3. Setup application directory & logs directory
APP_DIR="/opt/donatily"
LOG_DIR="/var/log/donatily"
mkdir -p "$LOG_DIR"
rm -rf "$APP_DIR"
git clone "${app_repo_url}" "$APP_DIR"

cd "$APP_DIR/backend"

# 4. Create Python virtual environment & install requirements
python3.11 -m venv venv
./venv/bin/pip install --upgrade pip
./venv/bin/pip install -r requirements.txt

# 5. Create .env configuration
cat > .env <<EOF
DEBUG=False
SECRET_KEY=$DJANGO_SECRET_KEY
ALLOWED_HOSTS=*
CSRF_TRUSTED_ORIGINS=http://${alb_dns_name},https://${alb_dns_name},http://127.0.0.1:8080,http://localhost:8080

DB_ENGINE=postgresql
DB_NAME=${db_name}
DB_USER=${db_user}
DB_PASSWORD=$RDS_PASSWORD
DB_HOST=${db_host}
DB_PORT=5432

CORS_ALLOWED_ORIGINS=http://${alb_dns_name},https://${alb_dns_name},http://127.0.0.1:8000,http://localhost:8000

USE_S3=True
AWS_STORAGE_BUCKET_NAME=${s3_bucket}
AWS_S3_REGION_NAME=${aws_region}

AWS_SNS_TOPIC_ARN=${sns_app_topic_arn}
AWS_SNS_REGION=${aws_region}
BACKUP_BUCKET_NAME=${backup_bucket}

EMAIL_NOTIFICATIONS_ENABLED=${email_notifications_enabled}
EMAIL_HOST=${smtp_host}
EMAIL_PORT=${smtp_port}
EMAIL_HOST_USER=${smtp_username}
EMAIL_HOST_PASSWORD=$SMTP_PASSWORD
EMAIL_USE_TLS=${smtp_use_tls}
EMAIL_USE_SSL=${smtp_use_ssl}
EMAIL_TIMEOUT=20
DEFAULT_FROM_EMAIL=${smtp_from_email}

ACCESS_TOKEN_MINUTES=60
REFRESH_TOKEN_DAYS=7
EOF
chmod 600 .env

# 6. Wait for PostgreSQL RDS to be reachable
echo "Waiting for RDS PostgreSQL to accept connections..."
for i in {1..40}; do
  if python3.11 -c "import socket; s = socket.socket(); s.settimeout(3); s.connect(('${db_host}', 5432)); s.close(); exit(0)" 2>/dev/null; then
    echo "PostgreSQL is reachable!"
    break
  fi
  sleep 5
done

# 7. Run collectstatic, migrations & demo seed data
./venv/bin/python manage.py collectstatic --noinput || true
./venv/bin/python manage.py migrate --noinput
./venv/bin/python manage.py init_admin || true

# 8. Create Systemd Service with centralized log files
cat > /etc/systemd/system/donatily-backend.service <<'SERVICE'
[Unit]
Description=Donatily Backend Gunicorn
After=network.target

[Service]
User=root
WorkingDirectory=/opt/donatily/backend
EnvironmentFile=/opt/donatily/backend/.env
ExecStart=/opt/donatily/backend/venv/bin/gunicorn config.wsgi:application --bind 0.0.0.0:8080 --workers 2 --threads 2 --timeout 60 --access-logfile /var/log/donatily/backend-access.log --error-logfile /var/log/donatily/backend-error.log --capture-output
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
SERVICE

systemctl daemon-reload
systemctl enable --now donatily-backend

# 9. Configure & start CloudWatch Agent (Application + System logs)
cat > /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json <<EOF
{
  "logs": {
    "logs_collected": {
      "files": {
        "collect_list": [
          {
            "file_path": "/var/log/donatily/backend-access.log",
            "log_group_name": "${cw_log_group_app}",
            "log_stream_name": "{instance_id}/backend-access"
          },
          {
            "file_path": "/var/log/donatily/backend-error.log",
            "log_group_name": "${cw_log_group_app}",
            "log_stream_name": "{instance_id}/backend-error"
          },
          {
            "file_path": "/var/log/messages",
            "log_group_name": "${cw_log_group_system}",
            "log_stream_name": "{instance_id}/backend-messages"
          },
          {
            "file_path": "/var/log/cloud-init-output.log",
            "log_group_name": "${cw_log_group_system}",
            "log_stream_name": "{instance_id}/backend-cloud-init"
          }
        ]
      }
    }
  }
}
EOF

/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl -a fetch-config -m ec2 -s -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json

# 10. Configure RDS -> S3 automated backup script & daily systemd timer
cat > /usr/local/bin/backup-rds-to-s3.sh <<'BACKUP'
#!/bin/bash
set -euo pipefail
source /opt/donatily/backend/.env
if [ -z "$${BACKUP_BUCKET_NAME:-}" ]; then
  echo "BACKUP_BUCKET_NAME is empty, skipping S3 backup."
  exit 0
fi
TIMESTAMP=$(date -u +%Y%m%d-%H%M%S)
DUMP_FILE="/tmp/donatily-rds-$TIMESTAMP.sql.gz"
PGPASSWORD="$DB_PASSWORD" pg_dump -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" | gzip > "$DUMP_FILE"
aws s3 cp "$DUMP_FILE" "s3://$BACKUP_BUCKET_NAME/rds-backups/donatily-rds-$TIMESTAMP.sql.gz" --region "$AWS_S3_REGION_NAME"
rm -f "$DUMP_FILE"
echo "RDS backup uploaded to s3://$BACKUP_BUCKET_NAME/rds-backups/donatily-rds-$TIMESTAMP.sql.gz"
BACKUP
chmod 700 /usr/local/bin/backup-rds-to-s3.sh

cat > /etc/systemd/system/donatily-rds-backup.service <<'BSERVICE'
[Unit]
Description=Donatily RDS PostgreSQL Backup to S3
After=network.target

[Service]
Type=oneshot
ExecStart=/usr/local/bin/backup-rds-to-s3.sh
BSERVICE

cat > /etc/systemd/system/donatily-rds-backup.timer <<'BTIMER'
[Unit]
Description=Daily Donatily RDS Backup to S3

[Timer]
OnCalendar=*-*-* 02:00:00 UTC
Persistent=true

[Install]
WantedBy=timers.target
BTIMER

systemctl daemon-reload
systemctl enable --now donatily-rds-backup.timer

echo "=== Donatily Backend Setup Completed Successfully ==="
