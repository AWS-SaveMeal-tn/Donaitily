#!/bin/bash
set -euxo pipefail

dnf -y install nginx

cat >/etc/nginx/conf.d/health.conf <<'NGINX'
server {
  listen 80 default_server;
  location /health { return 200 "OK\n"; add_header Content-Type text/plain; }
  location / { root /usr/share/nginx/html; index index.html; }
}
NGINX

systemctl enable --now nginx

cat >/usr/share/nginx/html/index.html <<HTML
<!doctype html>
<html lang="fr">
<body>
  <h1>Donatily — L4 Frontend</h1>
  <p>Instance ASG frontend. ALB Health check: /health</p>
</body>
</html>
HTML

DB_HOST="${db_host}"
S3_BUCKET="${s3_bucket}"
echo "DB_HOST=$DB_HOST" >> /etc/environment
echo "S3_BUCKET=$S3_BUCKET" >> /etc/environment
