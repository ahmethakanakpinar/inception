FROM debian:bookworm

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl \
    && rm -rf /var/lib/apt/lists/* \
    && curl -fsSL https://github.com/portainer/portainer/releases/download/2.45.6/portainer-2.45.6-linux-amd64.tar.gz \
        | tar -xz -C /opt

WORKDIR /opt/portainer

EXPOSE 9443

CMD ["./portainer", "--http-disabled", "--admin-password-file", "/run/secrets/portainer_password"]
