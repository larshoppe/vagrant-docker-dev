#!/usr/bin/env bash
# Neuen Shopware-Shop nach httpdocs/web installieren. Aufruf in der VM:
#   shopware-install <APP_URL> [Version]
# Bricht ab, wenn dort schon ein Shop liegt.
set -euo pipefail
url="${1:?Aufruf: shopware-install http://HOSTNAME.vs:8080 [Version]}"
version="${2:-}"
target=/var/www/html/web

[ ! -e "$target/composer.json" ] || { echo "In httpdocs/web liegt bereits ein Projekt, Abbruch."; exit 1; }

# Erst im Container anlegen: schneller als vboxsf, und web/ ist wegen der
# Volume-Mountpunkte nie leer (create-project verlangt ein leeres Ziel).
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
composer create-project --no-interaction shopware/production "$tmp/shop" $version
cp -r --preserve=mode,links "$tmp/shop/." "$target/"

cd "$target"
cat > .env.local <<EOF
APP_ENV=prod
APP_URL=$url
APP_SECRET=$(php -r 'echo bin2hex(random_bytes(32));')
INSTANCE_ID=$(php -r 'echo bin2hex(random_bytes(16));')
DATABASE_URL=mysql://root:${MYSQL_ROOT_PASSWORD}@mysql:3306/db
MAILER_DSN=null://null
EOF
php bin/console system:install --basic-setup --create-database \
  --shop-locale=de-DE --shop-currency=EUR --no-interaction
