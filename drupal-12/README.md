# Vagrant-Umgebung für Drupal 12

Lokale Entwicklungsumgebung: eine Debian-13-VM (VirtualBox) als CLI-Umgebung, in der die eigentliche Laufzeit als Docker-Container läuft (Apache mit PHP 8.6, MySQL 9.7 LTS, phpMyAdmin).

Dieses Repo enthält nur die Infrastruktur. Der Anwendungscode liegt in `httpdocs/` und ist ein eigenes Git-Repo.

## Voraussetzungen

- VirtualBox
- Vagrant mit dem Plugin `vagrant-hostmanager` (pflegt die Hosts-Einträge auf dem Laptop):

  ```bash
  vagrant plugin install vagrant-hostmanager
  ```

## Einrichtung

1. **Konfiguration anlegen**

   ```bash
   cp xample.vagrantconfig.yaml vagrantconfig.yaml
   ```

   Dann IP, Hostname und Ports eintragen (siehe [vagrantconfig.yaml](#vagrantconfigyaml)). Die Datei ist gitignored, projektspezifische Werte landen also nicht im Repo.

2. **Anwendungscode bereitstellen**

   Das Projekt-Repo nach `httpdocs/` klonen. Der Docroot ist `httpdocs/web`. Für einen ersten Test ohne Projekt reicht `cp -r xample.httpdocs httpdocs`.

3. **SSH-Keys (optional)**

   Braucht die VM Zugriff auf private Repos oder Server, die Schlüssel in einen Ordner `.ssh/` neben dem `Vagrantfile` legen. Beim Provisionieren werden die Dateien nach `~/.ssh/` in der VM kopiert. Der Ordner ist gitignored.

4. **Staging-Sync (optional)**

   ```bash
   cp xample.sync_stage sync_stage
   chmod +x sync_stage
   ```

   In `sync_stage` den Platzhalter `TO_STAGE` durch das rsync-Ziel ersetzen.

5. **VM starten**

   ```bash
   vagrant up
   ```

   Der erste Start dauert länger: Er installiert PHP-CLI, Composer und Docker in der VM, baut das Apache-Image und startet die Container.

6. **Abhängigkeiten installieren**

   ```bash
   vagrant ssh -c "cd /vagrant_data && composer install"
   ```

## vagrantconfig.yaml

```yaml
network:
  ip: 192.168.56.90
  hostname: mein-projekt.vs
  ports:
    8080: 8190
    8086: 8290
```

| Schlüssel | Bedeutung |
|---|---|
| `ip` | IP der VM im Host-only-Netz `192.168.56.x`, pro Projekt eindeutig |
| `hostname` | Hostname der VM, wird von `vagrant-hostmanager` auf die `ip` eingetragen |
| `manage_host` | optional, Standard `true`; `false` lässt die Hosts-Datei des Hosts unangetastet (z. B. auf Rechnern ohne sudo) |
| `host_ip` | optional, bindet die Port-Weiterleitungen nur an diese Adresse (z. B. `127.0.0.1`) |
| `ports` | Paare `Guest-Port: Host-Port` |

Jedes Port-Paar bewirkt zwei Dinge:

- **Weiterleitung für `localhost`:** `localhost:<Host-Port>` auf dem Laptop führt zum Guest-Port der VM. Der Host-Port muss über alle gleichzeitig laufenden VMs hinweg eindeutig sein.
- **Zusätzlicher Docker-Port:** Der Host-Port wird in der VM auf denselben Container veröffentlicht wie der Guest-Port. Dadurch funktioniert auch `<hostname>:<Host-Port>`.

Der zweite Punkt ist nötig, weil der Hostname direkt auf die VM zeigt und die Weiterleitung für `localhost` dabei nicht greift. Das `Vagrantfile` erzeugt die zusätzlichen Ports als Compose-Override in der VM (`/home/vagrant/docker-compose.override.yml`); die `docker/docker-compose.yml` bleibt unverändert.

Der Guest-Port muss ein Port sein, den ein Service in `docker/docker-compose.yml` veröffentlicht (hier 8080 für Apache und 8086 für phpMyAdmin). Paare mit anderen Guest-Ports werden nur weitergeleitet.

### Erreichbare Adressen im Beispiel

| Dienst | über den Hostnamen | über localhost |
|---|---|---|
| Webseite | `http://mein-projekt.vs:8080/` oder `http://mein-projekt.vs:8190/` | `http://localhost:8190/` |
| phpMyAdmin | `http://mein-projekt.vs:8086/` oder `http://mein-projekt.vs:8290/` | `http://localhost:8290/` |
| MySQL | `mein-projekt.vs:8083` | nicht weitergeleitet |

Die Datenbank heißt `db`, der Benutzer `root`. Das Passwort ist `root`, wenn in `docker/.env` kein eigenes steht (`MYSQL_ROOT_PASSWORD=…`, vor dem ersten Start setzen). Aus dem Apache-Container heraus heißt der DB-Host `mysql`.

MySQL 9 kennt `mysql_native_password` nicht mehr, alle Konten nutzen `caching_sha2_password`.

### VM-Ressourcen

Optional in `vagrantconfig.yaml` (Standard 4096 MB und 4 CPUs):

```yaml
vm:
  memory: 2048
  cpus: 2
```

### Ports nachträglich ändern

Nach einer Änderung an `ports`:

```bash
vagrant reload                             # Weiterleitung für localhost
vagrant provision --provision-with compose # zusätzliche Docker-Ports
```

Der zweite Befehl erstellt die betroffenen Container neu. Die Datenbank liegt in einem Volume und bleibt erhalten.

## Täglicher Gebrauch

```bash
vagrant up                                  # VM und Container starten
vagrant ssh                                 # Shell in der VM, Start in /vagrant_data
vagrant ssh -c "cd /vagrant_data && drush cr"
vagrant halt                                # VM stoppen
```

Composer und Drush laufen in der VM, nicht auf dem Laptop. `drush` liegt über `/vagrant_data/vendor/bin` im PATH.

## Aufbau

| Pfad | Zweck |
|---|---|
| `Vagrantfile` | VM-Definition, liest `vagrantconfig.yaml` |
| `bootstrap.sh` | Provisionierung der VM (PHP-CLI, Composer, MySQL-Client) |
| `docker/` | `docker-compose.yml` und `Dockerfile` der Laufzeit |
| `httpdocs/` | Anwendungscode (eigenes Repo), in der VM unter `/vagrant_data`, im Container unter `/var/www/html` |
| `xample.*` | Vorlagen für die gitignorten Dateien und Ordner |

## Fehlersuche

- **`<hostname>:<Host-Port>` antwortet nicht:** `vagrant provision --provision-with compose` ausführen und mit `vagrant ssh -c "docker ps"` prüfen, ob der Port beim Container aufgeführt ist.
- **Hostname wird nicht aufgelöst:** `vagrant hostmanager` trägt die Hosts-Einträge neu ein.
- **Port bereits belegt beim `vagrant up`:** Der Host-Port wird schon von einer anderen VM benutzt; in `vagrantconfig.yaml` einen freien wählen.
