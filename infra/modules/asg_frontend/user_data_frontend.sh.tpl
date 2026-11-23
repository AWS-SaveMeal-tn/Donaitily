#!/bin/bash
set -euxo pipefail

echo "=== Donatily Frontend Setup Starting ==="

# 1. Update & Install dependencies
dnf -y update || true
dnf -y install nginx python3.11 python3.11-pip git

# 2. Setup application directory
APP_DIR="/opt/donatily"
rm -rf "$APP_DIR"
git clone "${app_repo_url}" "$APP_DIR"

cd "$APP_DIR/frontend"

# 3. Create Python virtual environment & install requirements
python3.11 -m venv venv
./venv/bin/pip install --upgrade pip
./venv/bin/pip install -r requirements.txt

# 4. Create .env configuration
cat > .env <<EOF
DEBUG=False
SECRET_KEY=donatily-secret-prod-frontend-key-2026
ALLOWED_HOSTS=*
CSRF_TRUSTED_ORIGINS=http://${alb_dns_name},https://${alb_dns_name},http://127.0.0.1:8000,http://localhost:8000
BACKEND_API_URL=${backend_api_url}
API_TIMEOUT_SECONDS=20
EOF

# Désactiver l'exigence de cookie HTTPS car l'ALB fonctionne en HTTP (port 80)
sed -i 's/SESSION_COOKIE_SECURE = not DEBUG/SESSION_COOKIE_SECURE = False/g' config/settings.py
sed -i 's/CSRF_COOKIE_SECURE = not DEBUG/CSRF_COOKIE_SECURE = False/g' config/settings.py

# 5. Collect static files & migrate session sqlite
./venv/bin/python manage.py collectstatic --noinput || true
./venv/bin/python manage.py migrate --noinput || true

# 6. Create Systemd Service for Frontend Gunicorn
cat > /etc/systemd/system/donatily-frontend.service <<'SERVICE'
[Unit]
Description=Donatily Frontend Gunicorn
After=network.target

[Service]
User=root
WorkingDirectory=/opt/donatily/frontend
EnvironmentFile=/opt/donatily/frontend/.env
ExecStart=/opt/donatily/frontend/venv/bin/gunicorn config.wsgi:application --bind 127.0.0.1:8000 --workers 2 --threads 2 --timeout 60
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
SERVICE

systemctl daemon-reload
systemctl enable --now donatily-frontend

# 7. Configure Nginx as Reverse Proxy & Health check
cat > /etc/nginx/conf.d/donatily.conf <<'NGINX'
server {
    listen 80 default_server;
    server_name _;

    location /health {
        return 200 "OK\n";
        add_header Content-Type text/plain;
    }

    location /static/ {
        alias /opt/donatily/frontend/staticfiles/;
        expires 30d;
        add_header Cache-Control "public, no-transform";
    }

    location / {
        proxy_pass http://127.0.0.1:8000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
NGINX

# Remove default nginx welcome page config if present
rm -f /etc/nginx/conf.d/default.conf /etc/nginx/conf.d/health.conf || true

systemctl enable --now nginx
systemctl reload nginx || systemctl restart nginx

echo "=== Donatily Frontend Setup Completed Successfully ==="
