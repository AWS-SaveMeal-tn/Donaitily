#!/bin/bash
set -euxo pipefail

echo "=== Donatily Backend Setup Starting ==="

# 1. Update & Install dependencies
dnf -y update || true
dnf -y install python3.11 python3.11-pip git

# 2. Setup application directory
APP_DIR="/opt/donatily"
rm -rf "$APP_DIR"
git clone "${app_repo_url}" "$APP_DIR"

cd "$APP_DIR/backend"

# 3. Create Python virtual environment & install requirements
python3.11 -m venv venv
./venv/bin/pip install --upgrade pip
./venv/bin/pip install -r requirements.txt

# 4. Create .env configuration
cat > .env <<EOF
DEBUG=False
SECRET_KEY=donatily-secret-prod-backend-key-2026
ALLOWED_HOSTS=*
CSRF_TRUSTED_ORIGINS=http://${alb_dns_name},https://${alb_dns_name},http://127.0.0.1:8080,http://localhost:8080

DB_ENGINE=postgresql
DB_NAME=${db_name}
DB_USER=${db_user}
DB_PASSWORD=${db_password}
DB_HOST=${db_host}
DB_PORT=5432

CORS_ALLOWED_ORIGINS=http://${alb_dns_name},https://${alb_dns_name},http://127.0.0.1:8000,http://localhost:8000

USE_S3=True
AWS_STORAGE_BUCKET_NAME=${s3_bucket}
AWS_S3_REGION_NAME=${aws_region}

ACCESS_TOKEN_MINUTES=60
REFRESH_TOKEN_DAYS=7
EOF

# 5. Wait for PostgreSQL RDS to be reachable
echo "Waiting for RDS PostgreSQL to accept connections..."
for i in {1..40}; do
  if python3.11 -c "import socket; s = socket.socket(); s.settimeout(3); s.connect(('${db_host}', 5432)); s.close(); exit(0)" 2>/dev/null; then
    echo "PostgreSQL is reachable!"
    break
  fi
  sleep 5
done

# 6. Run migrations & demo seed data & collectstatic
./venv/bin/python manage.py collectstatic --noinput || true
./venv/bin/python manage.py migrate --noinput || true
./venv/bin/python manage.py seed_demo_data || true

# 7. Create Systemd Service
cat > /etc/systemd/system/donatily-backend.service <<'SERVICE'
[Unit]
Description=Donatily Backend Gunicorn
After=network.target

[Service]
User=root
WorkingDirectory=/opt/donatily/backend
EnvironmentFile=/opt/donatily/backend/.env
ExecStart=/opt/donatily/backend/venv/bin/gunicorn config.wsgi:application --bind 0.0.0.0:8080 --workers 2 --threads 2 --timeout 60
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
SERVICE

systemctl daemon-reload
systemctl enable --now donatily-backend

echo "=== Donatily Backend Setup Completed Successfully ==="
