#!/bin/bash
set -euxo pipefail

echo "=== Donatily Frontend Setup Starting ==="

# 1. Update & Install dependencies + CloudWatch Agent
dnf -y update || true
dnf -y install nginx python3.11 python3.11-pip git amazon-cloudwatch-agent

# 2. Fetch secret securely from AWS SSM Parameter Store (zero secret in user_data/Git)
DJANGO_SECRET_KEY=$(aws ssm get-parameter --name "${ssm_secret_key_param}" --with-decryption --query "Parameter.Value" --output text --region "${aws_region}")

# 3. Setup application directory & logs directory
APP_DIR="/opt/donatily"
LOG_DIR="/var/log/donatily"
mkdir -p "$LOG_DIR"
rm -rf "$APP_DIR"
git clone "${app_repo_url}" "$APP_DIR"

cd "$APP_DIR/frontend"

# 4. Create Python virtual environment & install requirements
python3.11 -m venv venv
./venv/bin/pip install --upgrade pip
./venv/bin/pip install -r requirements.txt

# 5. Create .env configuration
cat > .env <<EOF
DEBUG=False
SECRET_KEY=$DJANGO_SECRET_KEY
ALLOWED_HOSTS=*
CSRF_TRUSTED_ORIGINS=http://${alb_dns_name},https://${alb_dns_name},http://127.0.0.1:8000,http://localhost:8000
BACKEND_API_URL=${backend_api_url}
API_TIMEOUT_SECONDS=20
EOF
chmod 600 .env

# Désactiver l'exigence de cookie HTTPS car l'ALB fonctionne en HTTP (port 80)
sed -i 's/SESSION_COOKIE_SECURE = not DEBUG/SESSION_COOKIE_SECURE = False/g' config/settings.py
sed -i 's/CSRF_COOKIE_SECURE = not DEBUG/CSRF_COOKIE_SECURE = False/g' config/settings.py

# 6. Collect static files & migrate session sqlite
./venv/bin/python manage.py collectstatic --noinput || true
./venv/bin/python manage.py migrate --noinput || true

# 7. Create Systemd Service for Frontend Gunicorn with centralized log files
cat > /etc/systemd/system/donatily-frontend.service <<'SERVICE'
[Unit]
Description=Donatily Frontend Gunicorn
After=network.target

[Service]
User=root
WorkingDirectory=/opt/donatily/frontend
EnvironmentFile=/opt/donatily/frontend/.env
ExecStart=/opt/donatily/frontend/venv/bin/gunicorn config.wsgi:application --bind 127.0.0.1:8000 --workers 2 --threads 2 --timeout 60 --access-logfile /var/log/donatily/frontend-access.log --error-logfile /var/log/donatily/frontend-error.log --capture-output
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
SERVICE

systemctl daemon-reload
systemctl enable --now donatily-frontend

# 8. Configure Nginx as Reverse Proxy & Health check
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

# 9. Configure & start CloudWatch Agent (Nginx + App + System logs)
cat > /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json <<EOF
{
  "logs": {
    "logs_collected": {
      "files": {
        "collect_list": [
          {
            "file_path": "/var/log/nginx/access.log",
            "log_group_name": "${cw_log_group_nginx}",
            "log_stream_name": "{instance_id}/nginx-access"
          },
          {
            "file_path": "/var/log/nginx/error.log",
            "log_group_name": "${cw_log_group_nginx}",
            "log_stream_name": "{instance_id}/nginx-error"
          },
          {
            "file_path": "/var/log/donatily/frontend-access.log",
            "log_group_name": "${cw_log_group_app}",
            "log_stream_name": "{instance_id}/frontend-access"
          },
          {
            "file_path": "/var/log/donatily/frontend-error.log",
            "log_group_name": "${cw_log_group_app}",
            "log_stream_name": "{instance_id}/frontend-error"
          },
          {
            "file_path": "/var/log/messages",
            "log_group_name": "${cw_log_group_system}",
            "log_stream_name": "{instance_id}/frontend-messages"
          },
          {
            "file_path": "/var/log/cloud-init-output.log",
            "log_group_name": "${cw_log_group_system}",
            "log_stream_name": "{instance_id}/frontend-cloud-init"
          }
        ]
      }
    }
  }
}
EOF

/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl -a fetch-config -m ec2 -s -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json

echo "=== Donatily Frontend Setup Completed Successfully ==="
