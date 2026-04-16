#!/usr/bin/env bash
# Shared helpers for mise tasks

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
COMPOSE_DIR="$REPO_ROOT/compose"
BASE_FILE="$REPO_ROOT/compose.yaml"

# Detect container runtime: prefer docker, fall back to podman
if command -v docker &>/dev/null && docker info &>/dev/null; then
  CONTAINER_ENGINE="docker"
  COMPOSE_CMD="docker compose"
elif command -v podman &>/dev/null && podman info &>/dev/null; then
  CONTAINER_ENGINE="podman"
  if command -v podman-compose &>/dev/null; then
    COMPOSE_CMD="podman-compose"
  else
    COMPOSE_CMD="podman compose"
  fi
else
  if command -v docker &>/dev/null || command -v podman &>/dev/null; then
    echo "Error: Container runtime found but not running. Start Docker or Podman and try again."
  else
    echo "Error: Neither docker nor podman found in PATH"
  fi
  exit 1
fi

AVAILABLE_STACKS=(cache database queue observability traefik caddy mail storage)

build_compose_cmd() {
  local stacks=("$@")
  local cmd="$COMPOSE_CMD -f $BASE_FILE"

  if [[ ${#stacks[@]} -eq 0 ]]; then
    for stack in "${AVAILABLE_STACKS[@]}"; do
      local file="$COMPOSE_DIR/$stack.yaml"
      if [[ -f "$file" ]]; then
        cmd="$cmd -f $file"
      fi
    done
  else
    for stack in "${stacks[@]}"; do
      local file="$COMPOSE_DIR/$stack.yaml"
      if [[ ! -f "$file" ]]; then
        echo "Error: Unknown stack '$stack'"
        echo "Available: ${AVAILABLE_STACKS[*]}"
        exit 1
      fi
      cmd="$cmd -f $file"
    done
  fi

  echo "$cmd"
}

ensure_network_and_volumes() {
  $CONTAINER_ENGINE network inspect harbor >/dev/null 2>&1 || $CONTAINER_ENGINE network create harbor
  $CONTAINER_ENGINE volume inspect valkey-data >/dev/null 2>&1 || $CONTAINER_ENGINE volume create valkey-data
  $CONTAINER_ENGINE volume inspect postgres-data >/dev/null 2>&1 || $CONTAINER_ENGINE volume create postgres-data
  $CONTAINER_ENGINE volume inspect rabbitmq-data >/dev/null 2>&1 || $CONTAINER_ENGINE volume create rabbitmq-data
  $CONTAINER_ENGINE volume inspect grafana-data >/dev/null 2>&1 || $CONTAINER_ENGINE volume create grafana-data
  $CONTAINER_ENGINE volume inspect rustfs-data >/dev/null 2>&1 || $CONTAINER_ENGINE volume create rustfs-data
  $CONTAINER_ENGINE volume inspect caddy-data >/dev/null 2>&1 || $CONTAINER_ENGINE volume create caddy-data
  $CONTAINER_ENGINE volume inspect caddy-config >/dev/null 2>&1 || $CONTAINER_ENGINE volume create caddy-config
}
