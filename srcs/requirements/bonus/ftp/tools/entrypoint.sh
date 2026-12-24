#!/bin/sh
set -e

# The FTP user shares the UID of www-data (33), the owner of the WordPress files,
# so uploaded files can be used by WordPress.
if ! id "$FTP_USER" > /dev/null 2>&1; then
    useradd --non-unique --uid 33 --gid 33 \
        --home-dir /var/www/html --no-create-home "$FTP_USER"
    echo "$FTP_USER:$(cat /run/secrets/ftp_password)" | chpasswd
fi

exec "$@"
