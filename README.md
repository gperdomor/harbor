<p align="center">
  <img src=".github/banner.png" alt="Harbor" width="800" />
</p>

<h1 align="center">Harbor</h1>

<p align="center">
  Modular Docker Compose dev stack — run only what you need.
</p>

---

## Prerequisites

| Tool                                          | Version | Required | Notes                                      |
| --------------------------------------------- | ------- | -------- | ------------------------------------------ |
| [Docker](https://docs.docker.com/get-docker/) | 24+     | Yes      | Must include Compose V2 (`docker compose`) |
| [mise](https://mise.jdx.dev)                  | 2025.1+ | No       | Task runner for convenient CLI commands    |

> **Podman** is also supported. The mise tasks auto-detect Docker or Podman and use whichever is available.

## Quick Start

```bash
# 1. Clone the repository
git clone https://github.com/gperdomor/harbor.git && cd harbor

# 2. Copy and customize environment variables
cp .env.example .env

# 3. Trust the mise config (first time only)
mise trust

# 4. Start the stacks you need
mise run up cache database
```

## Available Stacks

| Stack           | Service       | Ports (default)     | UI / Dashboard                            |
| --------------- | ------------- | ------------------- | ----------------------------------------- |
| `cache`         | Valkey 8      | `6379`              | —                                         |
| `database`      | PostgreSQL 18 | `5432`              | —                                         |
| `queue`         | RabbitMQ 4    | `5672`, `15672`     | [localhost:15672](http://localhost:15672) |
| `observability` | Grafana LGTM  | `3000`, `4317/4318` | [localhost:3000](http://localhost:3000)   |
| `traefik`       | Traefik v3    | `80`, `443`, `8080` | [localhost:8080](http://localhost:8080)   |
| `caddy`         | Caddy 2       | `80`, `443`, `2019` | —                                         |
| `mail`          | Mailpit       | `1025`, `8025`      | [localhost:8025](http://localhost:8025)   |
| `storage`       | RustFS        | `9000`, `9001`      | [localhost:9001](http://localhost:9001)   |

> **Note:** `traefik` and `caddy` both bind to ports 80/443 by default. Use only one at a time, or change ports in `.env`.

## Usage

All commands are available as [mise](https://mise.jdx.dev) tasks:

```bash
mise run up cache database queue  # Start specific stacks
mise run up                       # Start all stacks
mise run down                     # Stop everything
mise run down cache               # Stop specific stacks
mise run logs queue               # Tail logs
mise run restart observability    # Restart a stack
mise run status                   # Show running services
mise run list                     # List available stacks
mise tasks                        # See all available tasks
```

### Manual Docker Compose

You can also use `docker compose` directly with `-f` flags:

```bash
docker compose -f compose.yaml -f compose/cache.yaml -f compose/database.yaml up -d
```

## Configuration

Copy `.env.example` to `.env` and customize ports and credentials:

```bash
cp .env.example .env
```

All ports and credentials have sensible defaults — you only need `.env` to override them.

### Postgres Init Scripts

Drop `.sql` files into `config/postgres/init/` — they run automatically on first start (when the data volume is empty).

### Caddy Configuration

Edit `config/caddy/Caddyfile` to add reverse proxy rules for your local services.

## Connecting from Other Projects

All services join the `harbor` Docker network. To connect from another project's Docker Compose:

```yaml
services:
  myapp:
    networks:
      - harbor

networks:
  harbor:
    external: true
```

### Connection Strings

| Service     | Connection string                                                   |
| ----------- | ------------------------------------------------------------------- |
| Postgres    | `postgresql://harbor:harborpass@localhost:5432/harbor`              |
| Valkey      | `redis://localhost:6379`                                            |
| RabbitMQ    | `amqp://harbor:harborpass@localhost:5672/harbor`                    |
| OTLP gRPC   | `http://localhost:4317`                                             |
| OTLP HTTP   | `http://localhost:4318`                                             |
| SMTP        | `smtp://localhost:1025`                                             |
| RustFS (S3) | endpoint=`http://localhost:9000` key=`harbor` secret=`harborsecret` |

> When connecting from another Docker container on the `harbor` network, replace `localhost` with the service name (e.g., `harbor-postgres`, `harbor-valkey`, `harbor-rustfs`).

## Cleanup

```bash
# Stop and remove containers
mise run down

# Remove containers and volumes (all data will be lost)
docker compose -f compose.yaml down -v
docker volume rm valkey-data postgres-data rabbitmq-data grafana-data rustfs-data caddy-data caddy-config 2>/dev/null || true
docker network rm harbor 2>/dev/null || true
```

## License

This project is licensed under the [MIT License](LICENSE).
