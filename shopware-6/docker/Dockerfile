FROM node:22-trixie-slim AS node

FROM php:8.4-apache
LABEL maintainer="Lars Hoppe <https://lars-hoppe.com>"

ENV APACHE_DOCUMENT_ROOT=/var/www/html/web/public

RUN sed -ri -e "s!/var/www/html!${APACHE_DOCUMENT_ROOT}!g" /etc/apache2/sites-available/*.conf \
 && sed -ri -e "s!/var/www/!${APACHE_DOCUMENT_ROOT}!g" /etc/apache2/apache2.conf /etc/apache2/conf-available/*.conf \
 && a2enmod rewrite headers

RUN apt-get update && apt-get install -y --no-install-recommends \
      git unzip jq libxml2-dev zlib1g-dev libzip-dev libpng-dev libjpeg-dev \
      libwebp-dev libfreetype6-dev libicu-dev \
 && rm -rf /var/lib/apt/lists/*

# Alle übrigen von Shopware verlangten Erweiterungen bringt das Basis-Image mit
RUN docker-php-ext-configure gd --with-freetype --with-jpeg --with-webp \
 && docker-php-ext-install -j"$(nproc)" mysqli pdo_mysql gd zip soap intl bcmath opcache

COPY shopware.ini /usr/local/etc/php/conf.d/zz-shopware.ini
COPY --chmod=755 install-shopware.sh /usr/local/bin/install-shopware

# Composer und Node.js (Storefront- und Administration-Build) laufen im Container
COPY --from=composer:2 /usr/bin/composer /usr/local/bin/composer
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -s ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
 && ln -s ../lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx

# Der Synced Folder gehört einer fremden uid, git verweigert sonst die Arbeit
RUN git config --system --add safe.directory '*'

# uid 1000 = vagrant. Die leeren Verzeichnisse geben den Docker-Volumes ihren Besitzer.
RUN usermod -u 1000 www-data && groupmod -g 1000 www-data \
 && mkdir -p /var/www/.composer /var/www/.npm \
      /var/www/html/web/public/bundles /var/www/html/web/var/cache \
 && chown -R www-data:www-data /var/www
