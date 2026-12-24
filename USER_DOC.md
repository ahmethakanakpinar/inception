# User documentation

## Services

| Service | What it does | Address |
|---|---|---|
| NGINX | HTTPS entry point of the WordPress site | https://aakpinar.42.fr |
| WordPress | The website and its administration panel | https://aakpinar.42.fr/wp-admin |
| MariaDB | Database of WordPress (internal only) | `mariadb:3306`, inside the Docker network |
| Redis | Cache for WordPress (internal only) | `redis:6379`, inside the Docker network |
| FTP | Access to the WordPress files | `ftp://aakpinar.42.fr`, port 21 |
| Website | Static page that presents the project | http://aakpinar.42.fr:8080 |
| Adminer | Web interface for the database | http://aakpinar.42.fr:8081 |
| Portainer | Web interface for the containers | https://aakpinar.42.fr:9443 |

The browser shows a warning on the HTTPS addresses because the certificates are self-signed. Accept it to continue.

## Start and stop

Run these commands from the root of the repository.

| Command | Effect |
|---|---|
| `make` | Build and start everything. The first start takes about a minute: WordPress is downloaded and installed. |
| `make down` | Stop and remove the containers. The website and the database are kept. |
| `make` (again) | Start again with the same data. |
| `make fclean` | Delete everything, including the website files and the database. |

The containers restart on their own after a crash or a reboot of the machine.

## Website and administration panel

- Website: https://aakpinar.42.fr
- Administration panel: https://aakpinar.42.fr/wp-admin

WordPress accounts:

| Account | Role | Username | Password |
|---|---|---|---|
| Administrator | administrator | `WP_ADMIN_USER` in `srcs/.env` | `secrets/wp_admin_password.txt` |
| Second user | editor | `WP_USER` in `srcs/.env` | `secrets/wp_user_password.txt` |

## Credentials

Passwords are never stored in git. They are kept in local files:

| File | Content |
|---|---|
| `srcs/.env` | Domain, database name, usernames and emails (no passwords) |
| `secrets/db_root_password.txt` | MariaDB `root` password |
| `secrets/db_password.txt` | MariaDB password of `MYSQL_USER` (used by WordPress and Adminer) |
| `secrets/wp_admin_password.txt` | WordPress administrator password |
| `secrets/wp_user_password.txt` | WordPress second user password |
| `secrets/ftp_password.txt` | Password of `FTP_USER` |
| `secrets/portainer_password.txt` | Password of the Portainer user `admin` |

Portainer always names its first user `admin`. The rule that forbids "admin" in the administrator name is about WordPress only.

To see a password, print its file:

```sh
cat secrets/wp_admin_password.txt
```

The passwords are applied once, when the data is created. To change them, edit the files and recreate the data with `make fclean && make`. A WordPress password can also be changed from the profile page of the user.

## Check that everything works

Containers and logs:

```sh
make ps        # every container is "Up", mariadb and wordpress are "healthy"
make logs      # logs of all services
docker logs nginx
```

Website and TLS:

```sh
curl -kI https://aakpinar.42.fr                                        # HTTP/1.1 200 OK
curl -I http://aakpinar.42.fr                                          # fails: port 80 is closed
openssl s_client -connect aakpinar.42.fr:443 -tls1_2 < /dev/null       # TLSv1.2 works
openssl s_client -connect aakpinar.42.fr:443 -tls1_3 < /dev/null       # TLSv1.3 works
openssl s_client -connect aakpinar.42.fr:443 -tls1_1 < /dev/null       # refused
```

Volumes (the output shows `/home/aakpinar/data/...`):

```sh
docker volume ls
docker volume inspect inception_mariadb inception_wordpress
```

Database (the password is in `secrets/db_password.txt`):

```sh
docker exec -it mariadb mariadb -u wpuser -p wordpress
```

Then, at the MariaDB prompt:

```sql
SHOW TABLES;
SELECT user_login FROM wp_users;
```

Redis:

```sh
docker exec wordpress wp redis status --allow-root   # Status: Connected
docker exec -it redis redis-cli monitor              # shows cache traffic while you browse the site
```

FTP (`ftpuser` and the password from `secrets/ftp_password.txt`):

```sh
curl -u ftpuser:PASSWORD ftp://aakpinar.42.fr/                 # list the WordPress files
curl -u ftpuser:PASSWORD -T hello.txt ftp://aakpinar.42.fr/    # upload a file
```

The uploaded file is then visible at https://aakpinar.42.fr/hello.txt.

Adminer: open http://aakpinar.42.fr:8081 and log in with these values:
- System: MySQL / MariaDB
- Server: `mariadb`
- Username: `wpuser`
- Password: the content of `secrets/db_password.txt`
- Database: `wordpress`

Portainer: open https://aakpinar.42.fr:9443 and log in as `admin` with the password from `secrets/portainer_password.txt`.

Restart after a crash: stop the main process of a container, then check that Docker started it again.

```sh
docker exec nginx sh -c 'kill 1'
docker ps                                       # nginx is "Up" again after a few seconds
docker inspect -f '{{.RestartCount}}' nginx     # the count went up by one
```
