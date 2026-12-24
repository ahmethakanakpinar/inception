*This project has been created as part of the 42 curriculum by aakpinar.*

# Inception

## Description

Inception is a system administration project. The goal is to set up a small web infrastructure with Docker Compose inside a virtual machine. Every service runs in its own container, built from `debian:bookworm` with its own Dockerfile. No ready-made image is used, only the Debian base image.

The mandatory part serves a WordPress site at `https://aakpinar.42.fr`:

- **NGINX** is the only entry point of the site: HTTPS on port 443, TLS 1.2 and 1.3 only.
- **WordPress + PHP-FPM** runs WordPress. It has no web server of its own.
- **MariaDB** stores the WordPress database.

The bonus part adds five services:

- **Redis**: object cache for WordPress.
- **FTP** (vsftpd): access to the WordPress files.
- **Static website**: a one-page presentation of the project.
- **Adminer**: a web interface for the database.
- **Portainer**: a web interface to monitor and manage the containers.

## Project description

### Docker in this project

Each service has a Dockerfile in `srcs/requirements/<service>/`. The file `srcs/docker-compose.yml` does the rest:

- builds every image and gives it the name of its service;
- connects the containers through one bridge network;
- attaches the volumes and the secrets.

The `Makefile` creates the data folders and runs Docker Compose.

Each container runs one main process in the foreground, as PID 1: `nginx -g 'daemon off;'`, `php-fpm8.2 -F`, `mariadbd`, and so on. Some services need a first-time setup: creating the database, installing WordPress, creating the FTP user. For those, a short entrypoint script does the setup once and then replaces itself with the main process using `exec`. No `tail -f`, `sleep` or infinite loop is used.

### Sources

| Path | Content |
|---|---|
| `Makefile` | Creates `/home/aakpinar/data/*` and runs Docker Compose |
| `srcs/docker-compose.yml` | Services, network, volumes and secrets |
| `srcs/.env` | Settings that are not secret: domain, database and user names (not in git) |
| `secrets/` | One password per file (not in git) |
| `srcs/requirements/mariadb/` | MariaDB server, its config and the database setup script |
| `srcs/requirements/nginx/` | NGINX and its TLS config. The self-signed certificate is created at build time |
| `srcs/requirements/wordpress/` | PHP-FPM pool config, WP-CLI and the WordPress setup script |
| `srcs/requirements/bonus/` | Redis, FTP, website, Adminer and Portainer |

### Main design choices

- **Base image.** `debian:bookworm` is the penultimate stable Debian release. Debian 13 "trixie" is the current stable one.
- **Image names.** Every image is tagged `<service>:inception`. Each image has the name of its service and no `latest` tag is created.
- **Configuration and passwords.** Values that are not secret come from `srcs/.env`. Passwords come from Docker secrets, mounted read-only in `/run/secrets/`. No password is written in a Dockerfile or stored in git.
- **Start order.** Health checks make WordPress wait for MariaDB and NGINX wait for PHP-FPM. The site is ready when `make` returns.
- **Restart policy.** Every service uses `restart: unless-stopped`, so a container that crashes is started again.
- **Site URL.** WordPress builds its URL from the host of the request. The site still works if the HTTPS port changes.
- **Bonus ports.** The subject allows extra ports for the bonus services: FTP (21 and 21000-21010), website (8080), Adminer (8081) and Portainer (9443). The WordPress site itself is only reachable through NGINX on port 443.
- **Docker socket.** Portainer needs `/var/run/docker.sock` to see the containers. This is the only bind mount of the project. The two data volumes are named volumes.

### Virtual Machines vs Docker

A virtual machine emulates a whole computer and runs its own kernel and operating system. It is strongly isolated, but heavy: it takes gigabytes of disk and needs time to boot. A Docker container shares the kernel of the host and only isolates processes (namespaces) and resources (cgroups). It starts in about a second, uses little disk and memory, and its image describes the environment in a way anyone can rebuild. This project uses both: the VM provides a clean Linux host, and Docker separates the services inside it.

### Secrets vs Environment Variables

Environment variables are easy to use, but anyone who can inspect the container can read them (`docker inspect`, `/proc`, child processes, logs). They are fine for settings that are not secret, such as the domain name or user names. Docker secrets are files mounted read-only in `/run/secrets/`, only in the containers that need them. They are not shown by `docker inspect` and are not part of the image. Here every password is a secret and `.env` holds the rest.

### Docker Network vs Host Network

With the host network, a container uses the network stack of the host directly. There is no isolation, every port the program opens is open on the host, and two services can conflict on the same port. A user-defined bridge network (`inception` here) gives the containers their own private network with a built-in DNS. They reach each other by service name (`mariadb:3306`, `wordpress:9000`, `redis:6379`), and only the ports listed under `ports:` are published on the host.

### Docker Volumes vs Bind Mounts

A bind mount maps any host path into a container. It depends on the folder layout of the host and Docker does not manage it. A named volume is created and managed by Docker (`docker volume ls`, `inspect`, `rm`) and is used by its name. The subject asks for named volumes whose data is stored in `/home/aakpinar/data`. The volumes therefore use the `local` driver with the options `type: none`, `o: bind` and `device: /home/aakpinar/data/<name>`. They are still Docker named volumes, and their data stays in that folder on the host.

## Instructions

You need a Linux virtual machine with Docker Engine, the Docker Compose plugin, `make` and `sudo`. The full setup is described in [DEV_DOC.md](DEV_DOC.md).

1. Point the domain to the local machine and create the data folder:
   ```sh
   echo "127.0.0.1 aakpinar.42.fr" | sudo tee -a /etc/hosts
   sudo mkdir -p /home/aakpinar/data
   sudo chown -R $USER:$USER /home/aakpinar
   ```
2. Create `srcs/.env` and the six files of `secrets/` as shown in [DEV_DOC.md](DEV_DOC.md).
3. Build and start everything:
   ```sh
   make
   ```
4. Open https://aakpinar.42.fr and accept the self-signed certificate.

| Command | Effect |
|---|---|
| `make` | Build the images and start the containers |
| `make down` | Stop and remove the containers (the data is kept) |
| `make clean` | Like `down`, and also remove the images |
| `make fclean` | Remove containers, images, volumes and `/home/aakpinar/data` |
| `make re` | `fclean`, then `make` |
| `make ps` | Show the state of the containers |
| `make logs` | Show the logs of all services |

How to use each service is explained in [USER_DOC.md](USER_DOC.md).

## Resources

- [Docker documentation](https://docs.docker.com/)
- [Dockerfile reference](https://docs.docker.com/reference/dockerfile/)
- [Docker build best practices](https://docs.docker.com/build/building/best-practices/)
- [Compose file reference](https://docs.docker.com/reference/compose-file/)
- [Docker volumes](https://docs.docker.com/engine/storage/volumes/) and [bind mounts](https://docs.docker.com/engine/storage/bind-mounts/)
- [Secrets in Docker Compose](https://docs.docker.com/compose/how-tos/use-secrets/)
- [Docker networking](https://docs.docker.com/engine/network/)
- [NGINX: configuring HTTPS servers](https://nginx.org/en/docs/http/configuring_https_servers.html)
- [MariaDB documentation](https://mariadb.com/docs/)
- [PHP-FPM configuration](https://www.php.net/manual/en/install.fpm.configuration.php)
- [WP-CLI commands](https://developer.wordpress.org/cli/commands/)
- [Redis key eviction](https://redis.io/docs/latest/develop/reference/eviction/)
- [vsftpd configuration](https://security.appspot.com/vsftpd/vsftpd_conf.html)
- [Adminer](https://www.adminer.org/)
- [Portainer documentation](https://docs.portainer.io/)
- [Debian releases](https://www.debian.org/releases/)

### AI usage

AI was used as a support tool for these tasks:

- **Learning:** explanations of the topics I needed to learn for this project, such as Docker, networks, volumes and TLS.
- **Virtual machine setup:** help with preparing the VM and installing Docker.
- **Documentation:** I got help and support while writing `README.md`, `USER_DOC.md` and `DEV_DOC.md`.
