FROM php:7.4-apache

# Use root user for installation
USER root

# Install necessary packages and dependencies
RUN apt-get update && apt-get install -y \
    libpng-dev \
    libjpeg62-turbo-dev \
    libfreetype6-dev \
    libxml2-dev \
    libxslt1-dev \
    libmcrypt-dev \
    libzip-dev \
    unzip \
    git \
    mc \
    && rm -rf /var/lib/apt/lists/*

# Install and configure PHP extensions
RUN docker-php-ext-configure gd --with-freetype=/usr/include/ --with-jpeg=/usr/include/ \
    && docker-php-ext-install -j$(nproc) \
    gd \
    pdo_mysql \
    mysqli \
    soap \
    xsl \
    zip \
    bcmath \
    intl \
    opcache

# Install mcrypt (important for Magento 1)
RUN pecl install mcrypt-1.0.3 \
    && docker-php-ext-enable mcrypt

# Enable Apache mod_rewrite
RUN a2enmod rewrite

# Copy custom php.ini
COPY php.ini $PHP_INI_DIR/php.ini

# Set working directory
WORKDIR /var/www/html

# Configure Apache
RUN sed -i 's!/var/www/html!/var/www/html!g' /etc/apache2/sites-available/000-default.conf

# Clean up
RUN apt-get clean && rm -rf /var/lib/apt/lists/*

# Default command
CMD ["apache2-foreground"]
