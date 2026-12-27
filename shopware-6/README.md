# Vagrant-Umgebung für Shopware 6

Lokale Entwicklungsumgebung: eine Debian-13-VM (VirtualBox), in der die eigentliche Laufzeit als Docker-Container läuft (Apache mit PHP 8.4, MySQL 8.4, phpMyAdmin). Composer, Node.js und `bin/console` laufen ebenfalls im Container.

Dieses Repo enthält nur die Infrastruktur. Der Shop-Code liegt in `httpdocs/` und gehört in ein eigenes Git-Repo.

## Voraussetzungen

- VirtualBox
- Vagrant mit dem Plugin `vagrant-hostmanager`:

  ```bash
  vagrant plugin install vagrant-hostmanager
  ```

## Neuen Shop einrichten

1. **Konfiguration anlegen**

   ```bash
   cp xample.vagrantconfig.yaml vagrantconfig.yaml
   mkdir -p httpdocs/web
   ```

   IP, Hostname und Ports eintragen (siehe [vagrantconfig.yaml](#vagrantconfigyaml)). Die Datei ist gitignored.

2. **VM starten**

   ```bash
   vagrant up
   ```

   Der erste Start dauert länger: Er installiert Docker, baut das Apache-Image und startet die Container. Bricht er dabei ab, genügt `vagrant provision --provision-with compose`.

3. **Shopware installieren**

   ```bash
   vagrant ssh -c "shopware-install http://HOSTNAME.vs:8080"
   ```

   Ohne weitere Angabe kommt die aktuelle Version, sonst als zweites Argument z. B. `6.7.17.1`. Das Skript bricht ab, wenn in `httpdocs/web` schon ein Shop liegt. Der Mailversand ist danach abgeschaltet (`MAILER_DSN=null://null`).

4. **Admin-Passwort ändern**

   Die Installation legt den Benutzer `admin` mit dem Shopware-Standardpasswort `shopware` an.

   ```bash
   vagrant ssh        # danach in der VM:
   in-web php bin/console user:change-password admin
   ```

**Vorhandenen Shop übernehmen:** das Shop-Repo nach `httpdocs/` klonen, `vagrant up`, dann `composer install`, `.env.local` anlegen (DB-Host `mysql`) und die Datenbank importieren oder nach der README des Shops neu aufbauen.

**Datenbankpasswort:** am besten vor dem ersten Start je Projekt einen eigenen Wert in `docker/.env` setzen (`MYSQL_ROOT_PASSWORD=…`, nicht in Git, Rechte 600). Ohne diese Datei ist es `root`. Bei bestehender Datenbank wirkt ein neuer Wert erst nach `ALTER USER`.

## vagrantconfig.yaml

```yaml
network:
  ip: 192.168.56.90
  hostname: mein-shop.vs
  ports:
    8080: 8190
    8086: 8290
```

| Schlüssel | Bedeutung |
|---|---|
| `network.ip` | IP der VM im Host-only-Netz `192.168.56.x`, pro Projekt eindeutig |
| `network.hostname` | Hostname der VM |
| `network.ports` | Paare `Guest-Port: Host-Port` |
| `network.manage_host` | optional, `false`: Hosts-Datei des Laptops nicht anfassen (kein sudo nötig) |
| `network.host_ip` | optional, z. B. `127.0.0.1`: Weiterleitungen nur an diese Adresse binden |
| `vm.memory`, `vm.cpus` | optional, Standard 4096 MB und 4 Kerne |

Jeder Host-Port wird zusätzlich in der VM auf denselben Container veröffentlicht. Dadurch funktionieren `localhost:<Host-Port>` und `<hostname>:<Host-Port>`. Das `Vagrantfile` erzeugt dafür `/home/vagrant/docker-compose.override.yml` in der VM.

### Erreichbare Adressen im Beispiel

| Dienst | Hostname | localhost |
|---|---|---|
| Storefront | `http://mein-shop.vs:8080/` | `http://localhost:8190/` |
| Administration | `http://mein-shop.vs:8080/admin` | `http://localhost:8190/admin` |
| phpMyAdmin | `http://mein-shop.vs:8086/` | `http://localhost:8290/` |
| MySQL | `mein-shop.vs:8083` | nicht weitergeleitet |

Shopware liefert die Storefront nur unter Adressen aus, die beim Verkaufskanal als Domain eingetragen sind. Für andere Adressen antwortet es mit Fehler 400.

Mit `manage_host: false` den Hosts-Eintrag selbst anlegen: `192.168.56.90 mein-shop.vs`.

### Ports nachträglich ändern

```bash
vagrant reload                             # Weiterleitung für localhost
vagrant provision --provision-with compose # zusätzliche Docker-Ports
```

## Täglicher Gebrauch

```bash
vagrant up
vagrant ssh          # Shell in der VM, Start in /vagrant_data
vagrant halt
```

In der VM leiten Wrapper die Befehle in den Container `php_apache` um (Benutzer `www-data`):

| Befehl | Wirkung |
|---|---|
| `composer`, `node`, `npm`, `npx` | im aktuellen Unterordner von `/vagrant_data`, sonst in `httpdocs/web` |
| `bin/console …` | nur in einer interaktiven Shell in `httpdocs/web` |
| `in-web <Befehl>` | beliebiger Befehl, z. B. `in-web php bin/console cache:clear` |
| `shopware-install` | Neuinstallation, siehe oben |

Vom Laptop aus:

```bash
vagrant ssh -c "in-web php bin/console cache:clear"
```

## Aufbau

| Pfad | Zweck |
|---|---|
| `Vagrantfile` | VM-Definition, liest `vagrantconfig.yaml` |
| `bootstrap.sh` | Provisionierung der VM (Wrapper, MySQL-Client, DNS-Korrektur für Docker) |
| `docker/Dockerfile`, `docker/docker-compose.yml` | Laufzeit |
| `docker/shopware.ini` | PHP-Einstellungen für Shopware |
| `docker/install-shopware.sh` | Installationsskript im Container |
| `httpdocs/` | Shop-Code (eigenes Repo), in der VM `/vagrant_data`, im Container `/var/www/html` |
| `xample.*` | Vorlagen für die gitignorten Dateien und Ordner |

Datenbank, `public/bundles` und `var/cache` liegen in Docker-Volumes in der VM, weil das gemeinsame Verzeichnis dafür zu langsam oder unzuverlässig ist. `vagrant destroy` löscht sie, also vorher die Datenbank sichern.

## Fehlersuche

- **Keine Container nach `vagrant up`:** `vagrant provision --provision-with compose`, danach `vagrant ssh -c "docker ps"`.
- **Fehler 400 in der Storefront:** Die aufgerufene Adresse fehlt als Domain beim Verkaufskanal.
- **Hostname wird nicht aufgelöst:** `vagrant hostmanager` oder den Eintrag von Hand anlegen.
- **Port bereits belegt:** In `vagrantconfig.yaml` einen freien Host-Port wählen.
