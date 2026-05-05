# =============================================================================
# Dockerfile — PHP 5.6 + Apache for e-spacios.com local development
# =============================================================================
#
# Uses debian:bullseye + sury.org PHP repository (the only reliable source
# of PHP 5.6 packages that still builds on modern architectures).
# PHP 5.6 is 100% compatible with PHP 5.4 code.
# =============================================================================

FROM --platform=linux/amd64 debian:bullseye-slim

LABEL maintainer="e-spacios.com"
LABEL description="Local PHP 5.6 + Apache environment for e-spacios.com"

ENV DEBIAN_FRONTEND=noninteractive

# -----------------------------------------------------------------------------
# Base tools + sury.org PHP repository
# -----------------------------------------------------------------------------
RUN apt-get update && apt-get install -y --no-install-recommends \
        apt-transport-https \
        ca-certificates \
        curl \
        gnupg \
        lsb-release \
        git \
        vim \
        nano \
        less \
        unzip \
        zip \
    && curl -sSL https://packages.sury.org/php/apt.gpg \
         -o /etc/apt/trusted.gpg.d/php-sury.gpg \
    && echo "deb https://packages.sury.org/php/ bullseye main" \
         > /etc/apt/sources.list.d/php-sury.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
        apache2 \
        libapache2-mod-php5.6 \
        php5.6 \
        php5.6-mysql \
        php5.6-gd \
        php5.6-curl \
        php5.6-mbstring \
        php5.6-xml \
        php5.6-zip \
        php5.6-bcmath \
        php5.6-soap \
        php5.6-intl \
        php5.6-mcrypt \
        php5.6-opcache \
    && a2enmod php5.6 rewrite headers expires \
    && rm -rf /var/lib/apt/lists/*

# -----------------------------------------------------------------------------
# Apache + PHP config
# -----------------------------------------------------------------------------
RUN echo "ServerName localhost" >> /etc/apache2/apache2.conf

COPY docker/apache-vhost.conf /etc/apache2/sites-available/000-default.conf
COPY docker/php.ini /etc/php/5.6/apache2/conf.d/99-espacios.ini

# -----------------------------------------------------------------------------
# Working directory
# -----------------------------------------------------------------------------
WORKDIR /var/www/html

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=3s --start-period=15s --retries=3 \
    CMD curl -f http://localhost/ || exit 1

CMD ["apache2ctl", "-D", "FOREGROUND"]
