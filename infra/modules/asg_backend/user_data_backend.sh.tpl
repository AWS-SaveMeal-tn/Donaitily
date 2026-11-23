#!/bin/bash
set -euxo pipefail

dnf -y install python3-pip || true

cat >/opt/app.py <<'PYAPP'
#!/usr/bin/env python3
from http.server import HTTPServer, BaseHTTPRequestHandler
import os, json

class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == '/health':
            self.send_response(200)
            self.send_header('Content-Type', 'application/json')
            self.end_headers()
            self.wfile.write(json.dumps({"status": "ok", "role": "backend"}).encode())
        else:
            self.send_response(200)
            self.send_header('Content-Type', 'application/json')
            self.end_headers()
            self.wfile.write(json.dumps({"app": "donatily-backend", "db_host": os.environ.get("DB_HOST","")}).encode())
    def log_message(self, *args): pass

if __name__ == '__main__':
    HTTPServer(('', 8080), Handler).serve_forever()
PYAPP

DB_HOST="${db_host}"
S3_BUCKET="${s3_bucket}"
echo "DB_HOST=$DB_HOST" >> /etc/environment
echo "S3_BUCKET=$S3_BUCKET" >> /etc/environment

nohup python3 /opt/app.py &>/var/log/backend.log &
