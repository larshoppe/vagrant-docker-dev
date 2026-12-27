FROM php:8.4-apache
LABEL maintainer="Lars Hoppe <https://lars-hoppe.com>"


USER root

ENV APACHE_DOCUMENT_ROOT=/var/www/html/web

RUN sed -ri -e 's!/var/www/html!${APACHE_DOCUMENT_ROOT}!g' \
  /etc/apache2/sites-available/*.conf \
  /etc/apache2/apache2.conf \
  /etc/apache2/conf-available/*.conf


#RUN a2enmod rewrite headers

RUN cp /etc/apache2/mods-available/rewrite.load /etc/apache2/mods-enabled/ && \
    cp /etc/apache2/mods-available/headers.load /etc/apache2/mods-enabled/

#install some base extensions

RUN docker-php-ext-install mysqli pdo pdo_mysql

RUN apt update && apt install -y libxml2-dev zlib1g-dev libzip-dev \
      libpng-dev libjpeg-dev libwebp-dev libfreetype6-dev  && rm -rf /var/lib/apt/lists/*

RUN docker-php-ext-configure gd --with-freetype --with-webp --with-jpeg=/usr/include/ --enable-gd
RUN docker-php-ext-install gd
RUN docker-php-ext-install xml
RUN docker-php-ext-install xmlwriter
RUN docker-php-ext-install zip
RUN docker-php-ext-install soap
RUN docker-php-ext-install bcmath


RUN echo 'memory_limit = 256M' > /usr/local/etc/php/conf.d/docker-php-memlimit.ini
RUN echo 'upload_max_filesize = 256M' >> /usr/local/etc/php/conf.d/docker-php-memlimit.ini 
RUN echo 'post_max_size = 64M' >> /usr/local/etc/php/conf.d/docker-php-memlimit.ini
RUN echo 'output_buffering = 4096' >> /usr/local/etc/php/conf.d/docker-php-memlimit.ini


RUN usermod -u 1000 www-data && groupmod -g 1000 www-data
