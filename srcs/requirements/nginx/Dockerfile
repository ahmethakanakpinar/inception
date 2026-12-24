FROM debian:bookworm

# /var/www/html is removed so its sample page is not copied into the WordPress volume
RUN apt-get update \
    && apt-get install -y --no-install-recommends nginx openssl \
    && rm -rf /var/lib/apt/lists/* /var/www/html

RUN openssl req -x509 -nodes -newkey rsa:2048 -days 365 \
        -subj "/CN=aakpinar.42.fr" \
        -keyout /etc/ssl/private/inception.key \
        -out /etc/ssl/certs/inception.crt

COPY conf/nginx.conf /etc/nginx/nginx.conf

EXPOSE 443

CMD ["nginx", "-g", "daemon off;"]
