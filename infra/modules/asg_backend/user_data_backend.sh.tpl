#!/bin/bash
set -euxo pipefail

echo "=== Donatily Backend Setup Starting ==="

# 1. Update & Install dependencies + CloudWatch Agent
dnf -y update || true
dnf -y install python3.11 python3.11-pip git amazon-cloudwatch-agent

# 2. Fetch secrets securely from AWS SSM Parameter Store (zero secret in user_data/Git)
RDS_PASSWORD=$(aws ssm get-parameter --name "${ssm_db_password_param}" --with-decryption --query "Parameter.Value" --output text --region "${aws_region}")
DJANGO_SECRET_KEY=$(aws ssm get-parameter --name "${ssm_secret_key_param}" --with-decryption --query "Parameter.Value" --output text --region "${aws_region}")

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
./venv/bin/python manage.py migrate --noinput || true
./venv/bin/python manage.py seed_demo_data || true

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

echo "=== Donatily Backend Setup Completed Successfully ==="
