#!/bin/bash
# Reusable example of the lab's Apache bootstrap (not a verbatim execution transcript).
set -euo pipefail
dnf install -y httpd
systemctl enable --now httpd
printf '<h1>Healthcare Application Platform</h1><p>Served by %s</p>\n' "$(hostname)" > /var/www/html/index.html
