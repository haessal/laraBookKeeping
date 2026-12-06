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
        && npm install -g npm-check-updates \
        && corepack enable pnpm

# Install libraries required by Composer/Laravel
RUN apt-get update && apt-get upgrade -y && apt-get install -y --no-install-recommends \
            libonig-dev \
            libzip-dev \
        && apt-get clean && rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/* \
        && docker-php-ext-install bcmath mbstring zip pcntl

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
RUN php artisan route:clear && php artisan wayfinder:generate

# Generate frontend assets
RUN mkdir -p /app/public/build && pnpm run build


FROM php:8.5-apache AS production

LABEL  maintainer="haessal <haessal@mizutamauki.net>"

# Enable apache module 'rewrite'
RUN a2enmod rewrite

# Install the PHP pdo_mysql extention
RUN docker-php-ext-install pdo_mysql

# Modify files related to apache as follows
#  - Set up directory for logging
#  - Link from apache Document Root
#  - Change owner of files that are loaded to apache
RUN rm -R /var/log/apache2 \
    && mkdir -p /var/log/bookkeeping/apache2 \
    && mkdir -p /var/log/bookkeeping/laravel \
    && mkdir -p /var/book-keeping && cd /var/book-keeping \
    && mkdir -p storage && rm -Rf storage/logs && ln -s /var/log/bookkeeping/laravel storage/logs \
    && rm -R ../www/html && ln -s /var/book-keeping/public ../www/html \
    && chown -R www-data:www-data /var/book-keeping/storage \
    && chown -R www-data:www-data /var/log/bookkeeping

COPY --chown=www-data:www-data ./storage /var/book-keeping/storage

ENV APACHE_LOG_DIR=/var/log/bookkeeping/apache2

WORKDIR /var/book-keeping

# Copy the code of BookKeeping
COPY ./app /var/book-keeping/app
COPY ./bootstrap /var/book-keeping/bootstrap
COPY ./config /var/book-keeping/config
COPY ./database /var/book-keeping/database
COPY ./public /var/book-keeping/public
COPY ./resources /var/book-keeping/resources
COPY ./routes /var/book-keeping/routes
COPY ./storage /var/book-keeping/storage
COPY ./.npmrc \
     ./artisan ./components.json \
     ./composer.json ./composer.lock \
     ./package.json ./package-lock.json \
     ./pnpm-lock.yaml ./pnpm-workspace.yaml \
     ./README.md \
     ./tsconfig.json ./vite.config.ts \
     /var/book-keeping/

COPY --from=dependencies /app/node_modules /var/book-keeping/node_modules
COPY --from=dependencies /app/vendor /var/book-keeping/vendor

COPY --from=assets /app/bootstrap/cache /var/book-keeping/bootstrap/cache
COPY --from=assets /app/public/build /var/book-keeping/public/build
COPY --from=assets /app/resources/js/actions /var/book-keeping/resources/js/actions
COPY --from=assets /app/resources/js/routes /var/book-keeping/resources/js/routes
COPY --from=assets /app/resources/js/wayfinder /var/book-keeping/resources/js/wayfinder
