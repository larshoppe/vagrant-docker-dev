FROM php:8.6-apache

LABEL maintainer="Lars Hoppe <https://lars-hoppe.com>"

USER root

ENV APACHE_DOCUMENT_ROOT=/var/www/html/web

# Set DocumentRoot to /web (Drupal recommended-project)
RUN sed -ri -e 's!/var/www/html!${APACHE_DOCUMENT_ROOT}!g' \
  /etc/apache2/sites-available/*.conf \
  /etc/apache2/apache2.conf \
  /etc/apache2/conf-available/*.conf

RUN sed -ri 's#^\s*DocumentRoot\s+.*#DocumentRoot /var/www/html/web#' /etc/apache2/sites-available/000-default.conf
RUN printf '\n<Directory /var/www/html/web>\n  AllowOverride All\n  Require all granted\n</Directory>\n' >> /etc/apache2/sites-available/000-default.conf


# Enable needed Apache modules
RUN a2enmod rewrite headers

# Allow .htaccess overrides (needed for Clean URLs)
RUN printf '<Directory /var/www/html/web>\n  AllowOverride All\n  Require all granted\n</Directory>\n' \
  > /etc/apache2/conf-available/drupal-allowoverride.conf \
  && a2enconf drupal-allowoverride
# PHP extensions (pdo_mysql is required for MariaDB/MySQL)
RUN docker-php-ext-install pdo pdo_mysql mysqli

RUN apt update && apt install -y \
    libxml2-dev zlib1g-dev libzip-dev \
    libpng-dev libjpeg-dev libwebp-dev libfreetype6-dev \
    libonig-dev \
  && rm -rf /var/lib/apt/lists/*

RUN docker-php-ext-configure gd --with-freetype --with-webp --with-jpeg=/usr/include/ --enable-gd \
  && docker-php-ext-install gd

RUN docker-php-ext-install xml xmlwriter zip soap bcmath mbstring

# PHP settings
RUN { \
    echo 'memory_limit = 256M'; \
    echo 'upload_max_filesize = 256M'; \
    echo 'post_max_size = 256M'; \
    echo 'output_buffering = 4096'; \
  } > /usr/local/etc/php/conf.d/docker-php-custom.ini

# Match host UID/GID for mounted volumes
RUN usermod -u 1000 www-data && groupmod -g 1000 www-data
