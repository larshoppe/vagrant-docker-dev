#!/usr/bin/env bash
set -e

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

sudo apt-get update -y

sudo apt-get install -y \
  build-essential curl git libssl-dev man-db zip unzip default-mysql-client

# mariadb-client >= 11.4 verifies server certs by default; the mysql:8.4 container only has a self-signed one
printf '[client-mariadb]\nskip-ssl-verify-server-cert\n' | sudo tee /etc/mysql/conf.d/dev-no-ssl-verify.cnf > /dev/null

# composer, bin/console, node und npm laufen im Container php_apache (PHP, Node und
# DB-Host "mysql" gibt es nur dort). Die Wrapper übernehmen das aktuelle Verzeichnis,
# direkt in /vagrant_data (Start von "vagrant ssh") und außerhalb gilt httpdocs/web.
sudo tee /usr/local/bin/in-web > /dev/null <<'EOF2'
#!/usr/bin/env bash
dir="$(pwd -P)"
case "$dir" in
  /vagrant_data/*) dir="/var/www/html${dir#/vagrant_data}" ;;
  *) dir=/var/www/html/web ;;
esac
tty_flag="-i"
[ -t 0 ] && [ -t 1 ] && tty_flag="-it"
exec sudo docker exec $tty_flag -u www-data -w "$dir" php_apache "$@"
EOF2
for tool in composer node npm npx; do
  printf '#!/bin/sh\nexec in-web %s "$@"\n' "$tool" | sudo tee "/usr/local/bin/$tool" > /dev/null
done
# Das DB-Passwort kommt aus dem MySQL-Container, es steht in docker/.env oder docker-compose.yml
sudo tee /usr/local/bin/shopware-install > /dev/null <<'EOF2'
#!/usr/bin/env bash
pw="$(sudo docker exec php_mysql printenv MYSQL_ROOT_PASSWORD)"
exec sudo docker exec -u www-data -e MYSQL_ROOT_PASSWORD="$pw" php_apache install-shopware "$@"
EOF2
sudo chmod 755 /usr/local/bin/{in-web,composer,node,npm,npx,shopware-install}

if ! grep -q '^bin/console()' /home/vagrant/.profile; then
  cat >> /home/vagrant/.profile <<'EOF2'
alias l='ls -alF'
cd /vagrant_data
# bin/console ist App-Code und bleibt unverändert, die Funktion leitet nur um
bin/console() { in-web php bin/console "$@"; }
EOF2
fi
