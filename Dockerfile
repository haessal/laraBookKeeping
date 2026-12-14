FROM php:8.5 AS builder

ENV DEBIAN_FRONTEND=noninteractive

# Install 'unzip' command. (It is used by Composer)
ENV DEBCONF_NOWARNINGS=yes
RUN apt-get update && apt-get upgrade -y && apt-get install -y --no-install-recommends \
            unzip \
        && apt-get clean && rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

# Install Node.js 24 (LTS)
RUN curl -fsSL https://deb.nodesource.com/setup_24.x | bash - \
        && apt-get install -y nodejs \
        && apt-get clean && rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/* \
        && corepack enable pnpm

# Install Composer
RUN curl -sS https://getcomposer.org/installer | php && mv composer.phar /usr/local/bin/composer


FROM builder AS dependencies

WORKDIR /app

# Install Composer dependencies
COPY composer.json composer.lock ./

RUN composer install \
    --no-dev \
    --no-interaction \
    --no-progress \
    --prefer-dist \
    --optimize-autoloader \
    --no-scripts

# Install frontend dependencies
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml .npmrc ./

RUN pnpm install --frozen-lockfile


FROM dependencies AS assets

WORKDIR /app

COPY . /app

# Generate optimized autoloader and discover packages
RUN mkdir -p bootstrap/cache && composer dump-autoload \
    --no-dev \
    --optimize \
    --no-scripts \
    && php artisan package:discover --ansi

# Generate Wayfinder files
RUN mkdir -p storage/framework/views && \
    php artisan route:clear && php artisan wayfinder:generate

# Generate frontend assets
RUN mkdir -p /app/public/build && pnpm run build


FROM php:8.5-apache AS production

LABEL  maintainer="haessal <haessal@mizutamauki.net>"

# Enable apache module 'rewrite'
RUN a2enmod rewrite

# Install the PHP pdo_mysql extention
RUN docker-php-ext-install pdo_mysql

# Modify files related to apache as follows
#  - Set up directory for logging and 'storage' directory
#  - Change owner of files that are loaded to apache
#  - Link from apache Document Root
RUN cd /var/log && rm -R apache2 \
    && mkdir -p \
        bookkeeping/apache2 \
        bookkeeping/laravel \
    && chown -R www-data:www-data bookkeeping
ENV APACHE_LOG_DIR=/var/log/bookkeeping/apache2
RUN mkdir -p /var/book-keeping && cd /var/book-keeping \
    && mkdir -p \
        storage/app/private \
        storage/app/public \
        storage/cache/data \
        storage/framework/sessions \
        storage/framework/testing \
        storage/framework/views \
    && ln -s /var/log/bookkeeping/laravel storage/logs \
    && chown -R www-data:www-data storage
RUN rm -R /var/www/html && mkdir -p /var/book-keeping/public \
    && ln -s /var/book-keeping/public /var/www/html

WORKDIR /var/book-keeping

# Copy Laravel application files
COPY ./app /var/book-keeping/app
COPY ./bootstrap /var/book-keeping/bootstrap
COPY ./config /var/book-keeping/config
COPY ./database /var/book-keeping/database
COPY ./public /var/book-keeping/public
COPY ./resources/views /var/book-keeping/resources/views
COPY ./routes /var/book-keeping/routes

# Copy Laravel 'storage' directory
COPY --chown=www-data:www-data ./storage /var/book-keeping/storage

# Copy Laravel 'artisan about' command
COPY ./artisan /var/book-keeping/
COPY ./composer.json /var/book-keeping/

# Copy Composer dependencies
COPY --from=assets /app/vendor /var/book-keeping/vendor

# Copy generated files
COPY --from=assets /app/bootstrap/cache /var/book-keeping/bootstrap/cache
COPY --from=assets /app/public/build /var/book-keeping/public/build
