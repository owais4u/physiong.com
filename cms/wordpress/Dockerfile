ARG WORDPRESS_BASE=wordpress:php8.3-apache
FROM ${WORDPRESS_BASE}

COPY php/99-physiong.ini $PHP_INI_DIR/conf.d/99-physiong.ini
COPY plugins/physiong-content/ /usr/src/wordpress/wp-content/plugins/physiong-content/

WORKDIR /var/www/html
