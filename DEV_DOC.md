# Developer documentation

## Prerequisites

The project runs in a Linux virtual machine. It was set up on Debian 13 in VirtualBox. The machine needs `sudo`, `git`, `make`, Docker Engine and the Docker Compose plugin.

If your user cannot use `sudo` yet:

```sh
su -
apt install -y sudo
usermod -aG sudo <your-user>
exit
```

Then log out and log in again.

Install the tools, then Docker Engine from Docker's own apt repository:

```sh
sudo apt update
sudo apt install -y ca-certificates curl git make
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
sudo tee /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/debian
Suites: $(. /etc/os-release && echo "$VERSION_CODENAME")
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF
sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
sudo usermod -aG docker $USER
```

Log out and in again so the `docker` group applies, then check with `docker run --rm hello-world`.

Point the domain to the machine and create the data folder:

```sh
echo "127.0.0.1 aakpinar.42.fr" | sudo tee -a /etc/hosts
sudo mkdir -p /home/aakpinar/data
sudo chown -R $USER:$USER /home/aakpinar
```

## Configuration

Two things are kept out of git and must be created after cloning: `srcs/.env` and `secrets/`.

### srcs/.env

It holds the settings that are not secret:

```sh
cat > srcs/.env <<'EOF'
DOMAIN_NAME=aakpinar.42.fr

# MariaDB
MYSQL_DATABASE=wordpress
MYSQL_USER=wpuser

# WordPress
WP_TITLE=Inception
WP_ADMIN_USER=aakpinar
WP_ADMIN_EMAIL=aakpinar@student.42.fr
WP_USER=writer
WP_USER_EMAIL=writer@student.42.fr

# FTP (bonus)
FTP_USER=ftpuser
EOF
```

`WP_ADMIN_USER` must not contain "admin".

### secrets/

Each password goes in its own file, without a trailing newline. Rules:
- Use only letters and digits, because the passwords are inserted into SQL and shell commands.
- The Portainer password needs at least 12 characters.

```sh
mkdir -p secrets
printf '%s' 'DbRootPass42' > secrets/db_root_password.txt
printf '%s' 'DbUserPass42' > secrets/db_password.txt
printf '%s' 'WpAdminPass42' > secrets/wp_admin_password.txt
printf '%s' 'WpUserPass42' > secrets/wp_user_password.txt
printf '%s' 'FtpUserPass42' > secrets/ftp_password.txt
printf '%s' 'PortainerPass42' > secrets/portainer_password.txt
chmod 600 secrets/*.txt
```

Replace these example values with your own. Compose mounts each file in the containers that need it, as `/run/secrets/<name>`.

## Build and launch

| Command | Effect |
|---|---|
| `make` | Create the data folders, build the images, start the containers |
| `make down` | Stop and remove the containers and the network |
| `make clean` | `down`, and remove the images |
| `make fclean` | `clean`, remove the volumes and delete `/home/aakpinar/data` (asks for `sudo`) |
| `make re` | `fclean`, then `make` |
| `make ps` | State of the containers |
| `make logs` | Logs of all services |

`make` runs `docker compose -f srcs/docker-compose.yml up -d --build`. Compose builds each image from its Dockerfile and creates the `inception` network and the volumes. It then starts the containers in order:
1. mariadb;
2. wordpress, once MariaDB is healthy;
3. nginx, once PHP-FPM is running.

When `make` returns, the site is ready.

If Docker Hub refuses to send `debian:bookworm` (`toomanyrequests`), run `docker login` with a free Docker Hub account and run `make` again.

## Managing containers, images, volumes and the network

```sh
docker compose -f srcs/docker-compose.yml ps          # or: docker compose -p inception ps
docker compose -f srcs/docker-compose.yml logs -f nginx
docker compose -f srcs/docker-compose.yml restart wordpress
docker compose -f srcs/docker-compose.yml build --no-cache nginx
docker exec -it wordpress sh                          # open a shell in a container
docker images                                         # <service>:inception
docker network ls
docker network inspect inception
docker volume ls
docker volume inspect inception_wordpress
```

## Data and persistence

| Volume | Used by | Path in the container | Folder on the host |
|---|---|---|---|
| `inception_mariadb` | mariadb | `/var/lib/mysql` | `/home/aakpinar/data/mariadb` |
| `inception_wordpress` | wordpress, nginx, ftp | `/var/www/html` | `/home/aakpinar/data/wordpress` |
| `inception_portainer` | portainer | `/data` | `/home/aakpinar/data/portainer` |

These are named volumes of the `local` driver with `type: none`, `o: bind` and `device: <host folder>`, so their data stays in `/home/aakpinar/data`. The data survives `make down`, rebuilds and reboots. Only `make fclean` deletes it.

The data is initialised on the first start:
- The MariaDB entrypoint creates the database, its user and the root password when `/var/lib/mysql/<MYSQL_DATABASE>` does not exist yet.
- The WordPress entrypoint downloads and installs WordPress when `wp-config.php` does not exist yet. It also creates the second user and enables the Redis cache.

Later starts skip these steps. A change in `srcs/.env` or `secrets/` therefore needs `make fclean && make` to take effect.

## Changing a service port

After each change, run `make`. The images are rebuilt and the data is kept.

- **NGINX, 443 to 8443:**
  - In `nginx/conf/nginx.conf`, set `listen 8443 ssl;`.
  - In `docker-compose.yml`, set the nginx port to `"8443:8443"`.
  - In the nginx Dockerfile, set `EXPOSE 8443`.

  Then open https://aakpinar.42.fr:8443. WordPress takes its URL from the request, so the links follow the new port. Changing only the published port (`"8443:443"`) works as well.
- **PHP-FPM, 9000 to 9001:**
  - In `wordpress/conf/www.conf`, set `listen = 9001`.
  - In `nginx.conf`, set `fastcgi_pass wordpress:9001;`.
  - In the wordpress Dockerfile, set `EXPOSE 9001`.
- **MariaDB, 3306 to 3307:**
  - In `mariadb/conf/50-server.cnf`, set `port = 3307`.
  - In the mariadb Dockerfile, set `EXPOSE 3307`.

  WordPress keeps the database address in `wp-config.php`, which lives in the volume. After `make`, update it and restart WordPress:
  ```sh
  docker exec wordpress wp config set DB_HOST mariadb:3307 --allow-root
  docker restart wordpress
  ```
  In Adminer, use the server `mariadb:3307`.
- **Bonus services:** change the host side of their `ports:` mapping. For example, `"8090:8080"` makes the website available on port 8090.

## Project layout

```
.
├── Makefile
├── README.md  USER_DOC.md  DEV_DOC.md
├── secrets/                     # passwords, not in git
└── srcs/
    ├── .env                     # settings, not in git
    ├── docker-compose.yml
    └── requirements/
        ├── mariadb/             # Dockerfile, conf/50-server.cnf, tools/entrypoint.sh
        ├── nginx/               # Dockerfile, conf/nginx.conf
        ├── wordpress/           # Dockerfile, conf/www.conf, tools/entrypoint.sh
        └── bonus/
            ├── redis/           # Dockerfile, conf/redis.conf
            ├── ftp/             # Dockerfile, conf/vsftpd.conf, tools/entrypoint.sh
            ├── website/         # Dockerfile, index.html
            ├── adminer/         # Dockerfile
            └── portainer/       # Dockerfile
```
