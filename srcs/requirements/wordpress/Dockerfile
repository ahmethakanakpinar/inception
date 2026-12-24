FROM debian:bookworm

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        php8.2-fpm \
        php8.2-mysql \
        php8.2-redis \
        php8.2-zip \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /run/php

ADD --chmod=755 https://github.com/wp-cli/wp-cli/releases/download/v3.0.1/wp-cli-3.0.1.phar /usr/local/bin/wp

COPY conf/www.conf /etc/php/8.2/fpm/pool.d/www.conf
COPY --chmod=755 tools/entrypoint.sh /usr/local/bin/entrypoint.sh

WORKDIR /var/www/html

EXPOSE 9000

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["php-fpm8.2", "-F"]
