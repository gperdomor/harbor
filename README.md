<p align="center">
  <img src=".github/banner.png" alt="Harbor" width="800" />
</p>

<h1 align="center">Harbor</h1>

<p align="center">
  Local Docker Compose dev stack behind Traefik, with HTTPS dashboards on <code>*.local.dev</code>.
</p>

---

## Prerequisites

| Tool                                            | Version | Required | Notes                                                          |
| ----------------------------------------------- | ------- | -------- | -------------------------------------------------------------- |
| [Docker](https://docs.docker.com/get-docker/)   | 24+     | Yes      | Must include Compose V2 (`docker compose`)                     |
| [mise](https://mise.jdx.dev)                    | 2025.1+ | No       | Task runner for starting stacks and generating certs           |
| [mkcert](https://github.com/FiloSottile/mkcert) | any     | Yes      | Local TLS certs (auto-installed via Homebrew by the mise task) |

## Quick Start

```bash
# 1. Clone the repository
git clone https://github.com/gperdomor/harbor.git && cd harbor

# 2. Copy and customize environment variables
cp .env.example .env

# 3. Generate local TLS certificates (writes config/certs/cert.pem and key.pem)
mise trust
mise run generate-certs

# 4. Point the dashboard hostnames to localhost (see "Hostnames" below)

# 5. Start the stacks you need (or all of them with no arguments)
mise run up postgres valkey
```

## Services

Each stack lives in its own file under [compose/](compose/) and is pulled in by [docker-compose.yaml](docker-compose.yaml) via `include`. The stack name is the file name without `.yaml`.

| Stack                                       | Service               | Image                      | Host ports          | Dashboard                                                   |
| ------------------------------------------- | --------------------- | -------------------------- | ------------------- | ----------------------------------------------------------- |
| [traefik](compose/traefik.yaml)             | `traefik`             | Traefik v3.7               | `80`, `443`, `6379` | [traefik.local.dev](https://traefik.local.dev) (basic auth) |
| [postgres](compose/postgres.yaml)           | `postgres`, `adminer` | PostgreSQL 18.6, Adminer   | `5432`              | [adminer.local.dev](https://adminer.local.dev)              |
| [valkey](compose/valkey.yaml)               | `valkey`              | Valkey 9.1                 | via Traefik `6379`  | —                                                           |
| [rabbitmq](compose/rabbitmq.yaml)           | `rabbitmq`            | RabbitMQ 4.3 (management)  | `5672`              | [rabbitmq.local.dev](https://rabbitmq.local.dev)            |
| [observability](compose/observability.yaml) | `otel-lgtm`           | Grafana LGTM 0.35          | `4317`, `4318`      | [grafana.local.dev](https://grafana.local.dev)              |
| [openobserve](compose/openobserve.yaml)     | `openobserve`         | OpenObserve 1.0            | —                   | [openobserve.local.dev](https://openobserve.local.dev)      |
| [mailpit](compose/mailpit.yaml)             | `mailpit`             | Mailpit 1.31               | `1025`              | [mailpit.local.dev](https://mailpit.local.dev)              |
| [rustfs](compose/rustfs.yaml)               | `rustfs`              | RustFS 1.0 (S3-compatible) | `9000`              | [rustfs.local.dev](https://rustfs.local.dev)                |

Web UIs are not published on host ports; they are only reachable through Traefik over HTTPS. HTTP (`:80`) redirects to HTTPS. Valkey is exposed through a Traefik TCP entrypoint on `6379`. Every service depends on `traefik`, so it starts automatically.

## Usage

All commands are available as [mise](https://mise.jdx.dev) tasks. Pass stack names to target specific stacks; with no arguments, tasks apply to every stack.

```bash
mise run up                       # Start all stacks
mise run up postgres rabbitmq     # Start specific stacks (traefik comes along)
mise run down                     # Stop everything
mise run down rabbitmq            # Stop specific stacks
mise run logs observability       # Tail logs
mise run restart postgres         # Restart a stack
mise run ps mailpit               # Show services of specific stacks
mise run status                   # Show all services
mise run list                     # List available stacks
mise run generate-certs           # Generate local TLS certificates
mise tasks                        # See all available tasks
```

The tasks auto-detect Docker or Podman.

### Plain Docker Compose

Without mise, use service names instead of stack names:

```bash
docker compose up -d                    # Start everything
docker compose up -d postgres adminer   # Start specific services
docker compose logs -f rabbitmq         # Tail logs
docker compose down                     # Stop everything
```

## Configuration

All ports and credentials have defaults; `.env` only overrides them. See [.env.example](.env.example) for every variable.

| Variable                                  | Default                              | Used by                           |
| ----------------------------------------- | ------------------------------------ | --------------------------------- |
| `POSTGRES_USER` / `POSTGRES_PASSWORD`     | `admin`                              | Postgres                          |
| `POSTGRES_DB`                             | `harbor`                             | Postgres                          |
| `RABBITMQ_USER` / `RABBITMQ_PASSWORD`     | `admin`                              | RabbitMQ                          |
| `RABBITMQ_VHOST`                          | `harbor`                             | RabbitMQ                          |
| `GRAFANA_USER` / `GRAFANA_PASSWORD`       | `admin`                              | Grafana                           |
| `ZO_EMAIL` / `ZO_PASSWORD`                | `admin@example.com` / `Password123!` | OpenObserve root user             |
| `MAILPIT_USER` / `MAILPIT_PASSWORD`       | `admin`                              | Mailpit UI                        |
| `RUSTFS_ACCESS_KEY` / `RUSTFS_SECRET_KEY` | `admin`                              | RustFS                            |
| `TRAEFIK_AUTH`                            | `admin:admin`                        | Traefik dashboard (htpasswd hash) |

> These defaults are for local development only. Change them if the stack is reachable from other machines.

To generate a new `TRAEFIK_AUTH` value (the `$` must be escaped as `$$`):

```bash
htpasswd -nb admin "your-password" | sed -e 's/\$/\$\$/g'
```

### TLS Certificates

`mise run generate-certs` uses mkcert to create a locally trusted certificate for `*.local.dev`, `*.local.app`, `localhost`, `*.localhost`, `127.0.0.1` and `::1`. Traefik loads it from `config/certs/` via [config/traefik/dynamic/tls.yaml](config/traefik/dynamic/tls.yaml). The `.pem` files are git-ignored.

### Hostnames

`*.local.dev` does not resolve to your machine by default. Add the hosts to `/etc/hosts`:

```
127.0.0.1 traefik.local.dev adminer.local.dev rabbitmq.local.dev grafana.local.dev openobserve.local.dev mailpit.local.dev rustfs.local.dev
```

Or use a wildcard resolver such as dnsmasq for `*.local.dev`.

### Postgres Init Scripts

Drop `.sql` files into [config/postgres/init/](config/postgres/init/). They run automatically on first start (when the data volume is empty).

## Connecting from Other Projects

All services join the `proxy` Docker network. Attach another project to it:

```yaml
services:
  myapp:
    networks:
      - proxy

networks:
  proxy:
    external: true
```

To serve your app through Traefik with the same HTTPS setup, add labels:

```yaml
labels:
  - "traefik.enable=true"
  - "traefik.http.routers.myapp.rule=Host(`myapp.local.dev`)"
  - "traefik.http.routers.myapp.entrypoints=websecure"
  - "traefik.http.services.myapp.loadbalancer.server.port=3000"
```

### Connection Strings

With default credentials:

| Service     | From the host                                    | From the `proxy` network                        |
| ----------- | ------------------------------------------------ | ----------------------------------------------- |
| Postgres    | `postgresql://admin:admin@localhost:5432/harbor` | `postgresql://admin:admin@postgres:5432/harbor` |
| Valkey      | `redis://localhost:6379`                         | `redis://valkey:6379`                           |
| RabbitMQ    | `amqp://admin:admin@localhost:5672/harbor`       | `amqp://admin:admin@rabbitmq:5672/harbor`       |
| OTLP gRPC   | `http://localhost:4317`                          | `http://otel-lgtm:4317`                         |
| OTLP HTTP   | `http://localhost:4318`                          | `http://otel-lgtm:4318`                         |
| SMTP        | `smtp://localhost:1025`                          | `smtp://mailpit:1025`                           |
| RustFS (S3) | `http://localhost:9000`                          | `http://rustfs:9000`                            |

In Adminer, use `postgres` as the server name.

> When connecting from another Docker container on the `proxy` network, replace `localhost` with the service name (e.g., `postgres`, `valkey`, `rustfs`).

## Cleanup

```bash
mise run down            # Stop and remove containers
docker compose down -v   # Also remove volumes (all data will be lost)
```

## License

This project is licensed under the [MIT License](LICENSE).
