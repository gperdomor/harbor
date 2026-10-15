#!/usr/bin/env bash
# Shared helpers for mise tasks

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
COMPOSE_DIR="$REPO_ROOT/compose"
BASE_FILE="$REPO_ROOT/docker-compose.yaml"

# Detect container runtime: prefer docker, fall back to podman
if command -v docker &>/dev/null && docker info &>/dev/null; then
  COMPOSE_CMD="docker compose"
elif command -v podman &>/dev/null && podman info &>/dev/null; then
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

# One stack per file in compose/ (e.g. compose/postgres.yaml -> postgres)
AVAILABLE_STACKS=()
for file in "$COMPOSE_DIR"/*.yaml; do
  AVAILABLE_STACKS+=("$(basename "$file" .yaml)")
done

# Print the service names defined in the given stacks (nothing = all services)
# ponytail: naive YAML scan of 2-space keys under `services:`, swap for yq if files get fancier
resolve_services() {
  for stack in "$@"; do
    local file="$COMPOSE_DIR/$stack.yaml"
    if [[ ! -f "$file" ]]; then
      echo "Error: Unknown stack '$stack'" >&2
      echo "Available: ${AVAILABLE_STACKS[*]}" >&2
      exit 1
    fi
    awk '/^services:/ {s=1; next} /^[^ #]/ {s=0} s && /^  [A-Za-z0-9_.-]+:/ {sub(/:.*/, ""); print $1}' "$file"
  done
}

# Run a compose subcommand against the base file: compose <subcommand> [args...]
compose() {
  $COMPOSE_CMD -f "$BASE_FILE" "$@"
}
