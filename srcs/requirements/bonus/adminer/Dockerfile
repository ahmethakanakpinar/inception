FROM debian:bookworm

RUN apt-get update \
    && apt-get install -y --no-install-recommends php8.2-cli php8.2-mysql \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /var/www/adminer

ADD --chmod=644 https://github.com/vrana/adminer/releases/download/v6.3.3/adminer-6.3.3-mysql-en.php /var/www/adminer/index.php

EXPOSE 8081

USER www-data

CMD ["php", "-S", "0.0.0.0:8081", "-t", "/var/www/adminer"]
