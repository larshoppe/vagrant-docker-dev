#!/usr/bin/env bash
set -e

PHP_VERSION=8.6

sudo timedatectl set-timezone Europe/Berlin || true

# dhcpcd writes /etc/resolv.conf in steps: the IPv6 nameserver from the router advertisement
# (does not answer in VirtualBox NAT) comes before the IPv4 one (10.0.2.3). dockerd captures the
# nameservers when it starts the containers (restart policy), which happens before the IPv4 lease,
# so the containers end up without working DNS. Let dockerd wait (max. 60s) for an IPv4 nameserver.
sudo tee /usr/local/sbin/wait-for-ipv4-dns > /dev/null <<'EOF2'
#!/bin/sh
for i in $(seq 1 60); do
  if grep -E '^nameserver[[:space:]]+[0-9]+[.]' /etc/resolv.conf | grep -Evq '[[:space:]]127[.]'; then
    exit 0
  fi
  sleep 1
done
echo "wait-for-ipv4-dns: no IPv4 nameserver in /etc/resolv.conf after 60s, starting docker anyway"
exit 0
EOF2
sudo chmod 755 /usr/local/sbin/wait-for-ipv4-dns
sudo mkdir -p /etc/systemd/system/docker.service.d
sudo tee /etc/systemd/system/docker.service.d/wait-for-dns.conf > /dev/null <<'EOF2'
[Service]
ExecStartPre=/usr/local/sbin/wait-for-ipv4-dns
EOF2
sudo systemctl daemon-reload

sudo apt-get update -y
sudo apt-get install -y ca-certificates lsb-release apt-transport-https curl gnupg

# Debian 13 ships PHP 8.4 only; newer versions come from packages.sury.org
if [ ! -f /etc/apt/sources.list.d/php.sources ]; then
  curl -sSLo /tmp/debsuryorg-archive-keyring.deb https://packages.sury.org/debsuryorg-archive-keyring.deb
  sudo dpkg -i /tmp/debsuryorg-archive-keyring.deb
  sudo tee /etc/apt/sources.list.d/php.sources > /dev/null <<EOF2
Types: deb
URIs: https://packages.sury.org/php/
Suites: $(lsb_release -sc)
Components: main
Signed-By: /usr/share/keyrings/debsuryorg-archive-keyring.gpg
EOF2
fi

sudo apt-get update -y

sudo apt-get install -y \
  build-essential curl git libssl-dev man-db zip unzip default-mysql-client

# mariadb-client >= 11.4 verifies server certs by default; the mysql container only has a self-signed one
printf '[client-mariadb]\nskip-ssl-verify-server-cert\n' | sudo tee /etc/mysql/conf.d/dev-no-ssl-verify.cnf > /dev/null

# drush calls mysql with --defaults-file, which ignores the conf.d file above, so pass the option via drush.yml too
sudo -u vagrant mkdir -p /home/vagrant/.drush
sudo -u vagrant tee /home/vagrant/.drush/drush.yml > /dev/null <<'EOF2'
command:
  sql:
    options:
      extra: "-A --skip-ssl-verify-server-cert"
      extra-dump: "--skip-ssl-verify-server-cert"
EOF2

sudo apt-get install -y \
  php${PHP_VERSION}-cli php${PHP_VERSION}-common php${PHP_VERSION}-soap php${PHP_VERSION}-zip \
  php${PHP_VERSION}-curl php${PHP_VERSION}-mysql php${PHP_VERSION}-xml php${PHP_VERSION}-mbstring \
  php${PHP_VERSION}-gd php${PHP_VERSION}-bcmath

php -v

curl -sS https://getcomposer.org/installer -o composer-setup.php
php composer-setup.php
rm composer-setup.php
sudo mv composer.phar /usr/local/bin/composer
composer --version

if [ ! -d "/home/vagrant/.composer" ]; then
  echo "alias l='ls -alF'" >> /home/vagrant/.profile
  echo "cd /vagrant_data" >> /home/vagrant/.profile
  echo 'export PATH="/vagrant_data/vendor/bin:$PATH"' >> /home/vagrant/.profile
  sudo -u vagrant mkdir -p /home/vagrant/.composer
fi
