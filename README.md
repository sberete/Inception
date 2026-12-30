# Inception

A small web infrastructure built with Docker and Docker Compose, running inside a single virtual machine. One entry point on port 443 serves a WordPress site, a database admin panel, a static showcase site and a monitoring dashboard, all behind NGINX with TLS.

Built as the Inception project of the 42 curriculum.

## Architecture

```
                        HTTPS 443
                            |
                         [ nginx ]
                            |
        +-------------------+--------------------+
        |                   |                    |
   /var/www/html      /adminer/          /fatherfinder/
        |                   |                    |
   [ wordpress ] -----> [ adminer ]        [ static-site ]
     php-fpm 9000            |
        |                   |
   [ mariadb ] <------------+
        |
   [ redis ]  (WordPress object cache)
        |
   [ ftp ]    (port 21, same WordPress volume)

   [ uptime-kuma ]  -> kuma.sberete.42.fr (proxied by nginx)
```

Every container is built from `debian:bookworm` and runs on a private bridge network named `inception`. Only NGINX (443) and the FTP server (21) are published on the host.

## Services

| Service | Role | Exposed |
| --- | --- | --- |
| `nginx` | Reverse proxy, TLS termination, single entry point | host port 443 |
| `wordpress` | WordPress with php-fpm, no web server of its own | internal, port 9000 |
| `mariadb` | Database for WordPress | internal |
| `redis` | Object cache for WordPress | internal |
| `adminer` | Web UI for the database | `https://sberete.42.fr/adminer/` |
| `ftp` | vsftpd, rooted on the WordPress volume | host port 21 |
| `static-site` | Small HTML/CSS site | `https://sberete.42.fr/fatherfinder/` |
| `uptime-kuma` | Service monitoring dashboard | `https://kuma.sberete.42.fr` |

## Requirements

- Docker and Docker Compose on a Linux machine or VM
- These entries in `/etc/hosts`:

```
127.0.0.1  sberete.42.fr
127.0.0.1  kuma.sberete.42.fr
```

- A `srcs/.env` file with the configuration. It is not in the repository; `.gitignore` excludes it. The variables it must define are listed in [DEV_DOC.md](DEV_DOC.md#environment-variables): domain name, WordPress admin and author accounts, MariaDB database, user and passwords.

## Start and stop

```bash
make        # creates the data directories and starts everything
make down   # stops and removes the containers, data is kept
make fclean # stops everything and removes the volumes
make re     # fclean then all
```

The `all` target creates `/home/sberete/data/wordpress` and `/home/sberete/data/mariadb` before starting the stack.

## Access

| What | URL |
| --- | --- |
| WordPress | https://sberete.42.fr |
| WordPress admin | https://sberete.42.fr/wp-admin |
| Adminer | https://sberete.42.fr/adminer/ |
| Static site | https://sberete.42.fr/fatherfinder/ |
| Uptime Kuma | https://kuma.sberete.42.fr |

The certificate is self-signed, so the browser shows a warning the first time. That is expected for a local setup.

## Data and TLS

Two Docker volumes are bound to directories on the host, so the data survives a container restart or a `make down`:

| Volume | Host path | Used by |
| --- | --- | --- |
| `wordpress_data` | `/home/sberete/data/wordpress` | WordPress, NGINX, FTP |
| `mariadb_data` | `/home/sberete/data/mariadb` | MariaDB |

NGINX generates a self-signed certificate at build time with OpenSSL. It covers `sberete.42.fr` and `kuma.sberete.42.fr` through Subject Alternative Names, and only TLS 1.2 and 1.3 are enabled.

## First start

MariaDB and WordPress initialise themselves on the first launch:

- MariaDB creates the database and the WordPress user from the `.env` values
- WordPress installs itself with WP-CLI, creates the admin account and the author account, and configures Redis as its object cache
- WordPress waits for MariaDB to answer (`mysqladmin ping` loop) before it installs itself

Nothing is hardcoded: every account, name and password comes from `srcs/.env`.

## Documentation

- [DEV_DOC.md](DEV_DOC.md): repository structure, environment variables, Makefile targets, Compose file, services, persistence, TLS, how WordPress and MariaDB initialise
- [USER_DOC.md](USER_DOC.md): how to start, stop and reset the stack, how to reach each service, and the checks to run after a start

`USER_DOC.md` lists the accounts and says which variable holds each password. No password is written in the repository: every account, including the FTP user, is set from `srcs/.env`.

## Project structure

```
Inception
├── Makefile                     all, down, clean, fclean, re
├── DEV_DOC.md                   developer documentation
├── USER_DOC.md                  user documentation
└── srcs
    ├── docker-compose.yml       eight services, one bridge network, two volumes
    └── requirements
        ├── nginx                Dockerfile, nginx.conf, self-signed certificate
        ├── wordpress            Dockerfile, WP-CLI initialisation script
        ├── mariadb              Dockerfile, database initialisation script
        └── bonus
            ├── adminer          Dockerfile
            ├── redis            Dockerfile
            ├── ftp              Dockerfile, vsftpd initialisation script
            ├── static-site      Dockerfile, HTML and CSS
            └── uptime-kuma      Dockerfile
```

## Known limitations

- The host paths `/home/sberete/data/...` are written in the Compose file and in the Makefile. On another machine they have to be changed.
- The certificate is self-signed, so it is not trusted by browsers.
- The stack is meant to run on one machine: there is no orchestration, no replica and no external database.

## Credits

Salim Berete ([@sberete](https://github.com/sberete)), alone on this project.

## Resources

- [Docker documentation](https://docs.docker.com/)
- [Docker Compose documentation](https://docs.docker.com/compose/)
- [NGINX documentation](https://nginx.org/en/docs/)
- [WP-CLI](https://wp-cli.org/)
- [MariaDB documentation](https://mariadb.com/kb/en/)
- [Redis documentation](https://redis.io/docs/)
- [Uptime Kuma](https://github.com/louislam/uptime-kuma)

## Use of AI

AI (Claude by Anthropic) was used for research and documentation: understanding Docker concepts, looking up configuration options for NGINX, php-fpm and vsftpd, and checking WP-CLI and Redis cache documentation.
