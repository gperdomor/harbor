# Harbor

Docker Compose dev stack with modular, composable services. Run only what you need.

## Quick Start

```bash
cp .env.example .env        # customize ports/credentials
mise trust                   # trust the mise config (first time only)
mise run up cache database   # start just what you need
```

## Available Stacks

| Stack           | Service       | Ports (default)     | UI / Dashboard         |
| --------------- | ------------- | ------------------- | ---------------------- |
| `cache`         | Valkey        | `6379`              | —                      |
| `database`      | PostgreSQL 17 | `5432`              | —                      |
| `queue`         | RabbitMQ 4    | `5672`, `15672`     | http://localhost:15672 |
| `observability` | Grafana LGTM  | `3000`, `4317/4318` | http://localhost:3000  |
| `traefik`       | Traefik v3    | `80`, `443`, `8080` | http://localhost:8080  |
| `caddy`         | Caddy 2       | `80`, `443`, `2019` | —                      |
| `mail`          | Mailpit       | `1025`, `8025`      | http://localhost:8025  |
| `storage`       | RustFS        | `9000`, `9001`      | http://localhost:9001  |

> **Note**: `traefik` and `caddy` both use ports 80/443 by default. Use only one at a time, or change ports in `.env`.

## Usage

All commands are available as [mise](https://mise.jdx.dev) tasks:

```bash
# Start specific stacks
mise run up cache database queue

# Start all stacks
mise run up

# Stop everything
mise run down

# Stop specific stacks
mise run down cache

# View logs
mise run logs queue

# Restart a stack
mise run restart observability

# Show running services
mise run status

# List available stacks
mise run list

# See all available tasks
mise tasks
```

## Manual Docker Compose

You can also use `docker compose` directly with `-f` flags:

```bash
docker compose -f compose.yaml -f compose/cache.yaml -f compose/database.yaml up -d
```

## Configuration

Copy `.env.example` to `.env` and customize ports and credentials:

```bash
cp .env.example .env
```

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

# Also remove volumes (data)
docker compose -f compose.yaml down -v
docker volume rm valkey-data postgres-data rabbitmq-data grafana-data rustfs-data caddy-data caddy-config 2>/dev/null || true
docker network rm harbor 2>/dev/null || true
```
