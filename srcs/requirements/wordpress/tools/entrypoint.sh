#!/bin/sh
set -e

# First start only: download, configure and install WordPress.
if [ ! -f wp-config.php ]; then
    wp core download --allow-root

    wp config create --allow-root \
        --dbname="$MYSQL_DATABASE" \
        --dbuser="$MYSQL_USER" \
        --dbpass="$(cat /run/secrets/db_password)" \
        --dbhost=mariadb \
        --extra-php <<'PHP'
/* The site URL follows the requested host, so it still works if the HTTPS port changes */
define( 'WP_HOME', 'https://' . ( $_SERVER['HTTP_HOST'] ?? getenv( 'DOMAIN_NAME' ) ) );
define( 'WP_SITEURL', WP_HOME );
define( 'WP_REDIS_HOST', 'redis' );
define( 'WP_REDIS_PORT', 6379 );
PHP

    wp core install --allow-root \
        --url="https://$DOMAIN_NAME" \
        --title="$WP_TITLE" \
        --admin_user="$WP_ADMIN_USER" \
        --admin_password="$(cat /run/secrets/wp_admin_password)" \
        --admin_email="$WP_ADMIN_EMAIL" \
        --skip-email

    wp user create --allow-root "$WP_USER" "$WP_USER_EMAIL" \
        --role=editor \
        --user_pass="$(cat /run/secrets/wp_user_password)"

    wp plugin install redis-cache --activate --allow-root
    wp redis enable --allow-root

    chown -R www-data:www-data /var/www/html
fi

exec "$@"
