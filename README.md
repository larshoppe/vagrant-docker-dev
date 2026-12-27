# Vagrant + Docker: lokale Umgebungen für Drupal und Shopware

*Local development environments for Drupal 11, Drupal 12 and Shopware 6: a Debian VM (VirtualBox) managed by Vagrant, with the actual runtime in Docker containers. Documentation is in German.*

| Ordner | Für | Laufzeit |
|---|---|---|
| [`drupal-11/`](drupal-11/) | Drupal 11 | PHP 8.4, Apache, MySQL 8.2, phpMyAdmin |
| [`drupal-12/`](drupal-12/) | Drupal 12 | PHP 8.6, Apache, MySQL 9.7 LTS, phpMyAdmin |
| [`shopware-6/`](shopware-6/) | Shopware 6 | PHP 8.4, Apache, Node.js 22, MySQL 8.4, phpMyAdmin |

Jeder Ordner ist eigenständig: kopieren, `xample.vagrantconfig.yaml` nach `vagrantconfig.yaml` übernehmen, Werte eintragen, `vagrant up`. Die Einzelheiten stehen in der README des Ordners.

## Was die Umgebungen gemeinsam haben

- **Mehrere Projekte nebeneinander:** Jedes Projekt bekommt eine eigene VM mit eigener IP und eigenem Hostnamen.
- **Infrastruktur und Code getrennt:** Der Anwendungscode liegt in `httpdocs/` und bleibt ein eigenes Git-Repo.
- **Gleiche Ports über Hostname und `localhost`:** Das `Vagrantfile` erzeugt dafür ein Compose-Override in der VM.
- **DNS-Korrektur für Docker:** Der Docker-Dienst wartet beim Booten auf einen IPv4-Nameserver. Ohne das starten Container in VirtualBox-VMs manchmal ohne funktionierendes DNS.

## Nur für die lokale Entwicklung

Datenbankpasswort (`root`, wenn nicht anders gesetzt), abgeschaltete Zertifikatsprüfung des MySQL-Clients und phpMyAdmin sind bewusst bequem eingestellt. Nicht auf öffentlich erreichbaren Servern verwenden. Mit `network.host_ip: 127.0.0.1` sind die Port-Weiterleitungen nur vom eigenen Rechner erreichbar.

## Lizenz

[MIT](LICENSE) · [Lars Hoppe](https://lars-hoppe.com)
