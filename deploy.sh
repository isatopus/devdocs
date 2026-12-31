#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IMAGE_NAME="${DEVDOCS_IMAGE:-devdocs-dev}"
CONTAINER_NAME="${DEVDOCS_CONTAINER:-devdocs-all}"
VOLUME_NAME="${DEVDOCS_VOLUME:-devdocs-store}"
PORT="${PORT:-9292}"

DOWNLOAD_ALL=false
FORCE_DOWNLOAD=false
REGEN_CUSTOM=false
SKIP_DOWNLOAD=false

CUSTOM_DOCS=(
  quarkus
  exposed
  kafka
  kafka_clients
  prometheus
  grafana
  loki
  tempo
  mimir
  alloy
  gitlab_ci
  gitlab_cli
  awscli
  mongodb
  elasticsearch
)

OFFICIAL_DOCS=(
  docker
  fastapi
  kotlin~2
  kubectl
  kubernetes
  matplotlib
  nginx
  numpy~2.5
  openjdk~25
  opentofu~1.13
  pandas~3
  polars
  postgresql~19
  python~3.15
  pytorch~2.16
  rabbitmq
  redis
  requests
  scikit_learn
  spring_boot
)

usage() {
  cat <<EOF
Usage: $(basename "$0") [options]

Deploy DevDocs with the 35 curated enabled docs (15 custom + 20 official)
using Docker volume ($VOLUME_NAME) for fast Linux ext4 storage.

Options:
  --all             Download ALL official DevDocs packages (880+ docs, ~9 GB)
  --skip-download   Skip downloading official docs
  --force-download  Re-download official docs even if already present
  --regen-custom    Force re-scraping all 15 custom docs
  --port PORT       Host port to expose (default: $PORT)
  -h, --help        Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --all) DOWNLOAD_ALL=true; shift ;;
    --skip-download) SKIP_DOWNLOAD=true; shift ;;
    --force-download) FORCE_DOWNLOAD=true; shift ;;
    --regen-custom) REGEN_CUSTOM=true; shift ;;
    --port) PORT="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage; exit 1 ;;
  esac
done

echo "==> Checking Docker image: $IMAGE_NAME"
if ! docker image inspect "$IMAGE_NAME" >/dev/null 2>&1; then
  echo "==> Building $IMAGE_NAME from Dockerfile.dev..."
  docker build -f "$REPO_DIR/Dockerfile.dev" -t "$IMAGE_NAME" "$REPO_DIR"
fi

echo "==> Ensuring Docker volume: $VOLUME_NAME"
docker volume create "$VOLUME_NAME" >/dev/null

CUSTOM_CSV="$(IFS=,; echo "${CUSTOM_DOCS[*]}")"
OFFICIAL_CSV="$(IFS=,; echo "${OFFICIAL_DOCS[*]}")"

if [[ "$SKIP_DOWNLOAD" == "false" ]]; then
  DL_ARGS=("--skip=$CUSTOM_CSV")
  if [[ "$DOWNLOAD_ALL" == "false" ]]; then
    DL_ARGS+=("--only=$OFFICIAL_CSV")
    echo "==> Ensuring 20 curated official docs in $VOLUME_NAME..."
  else
    echo "==> Downloading ALL official DevDocs packages into $VOLUME_NAME..."
  fi
  if [[ "$FORCE_DOWNLOAD" == "true" ]]; then
    DL_ARGS+=("--force")
  fi
  docker run --rm \
    -v "$REPO_DIR:/devdocs" \
    -v "$VOLUME_NAME:/devdocs/public/docs" \
    "$IMAGE_NAME" \
    bundle exec ruby /devdocs/download_official.rb "${DL_ARGS[@]}"
fi

echo "==> Installing custom docs (${CUSTOM_DOCS[*]}) into $VOLUME_NAME..."
docker run --rm \
  -v "$REPO_DIR/public/docs:/seed:ro" \
  -v "$VOLUME_NAME:/store" \
  "$IMAGE_NAME" \
  sh -c '
    for slug in '"${CUSTOM_DOCS[*]}"'; do
      if [ -d "/seed/$slug" ] && [ -f "/seed/$slug/meta.json" ]; then
        rm -rf "/store/$slug"
        cp -a "/seed/$slug" "/store/$slug"
      fi
    done
  '

MISSING_CUSTOM=()
for slug in "${CUSTOM_DOCS[@]}"; do
  if [[ "$REGEN_CUSTOM" == "true" ]]; then
    MISSING_CUSTOM+=("$slug")
  else
    EXISTS="$(docker run --rm -v "$VOLUME_NAME:/store:ro" "$IMAGE_NAME" \
      sh -c "[ -f /store/$slug/meta.json ] && echo yes || echo no")"
    if [[ "$EXISTS" != "yes" ]]; then
      MISSING_CUSTOM+=("$slug")
    fi
  fi
done

if [[ ${#MISSING_CUSTOM[@]} -gt 0 ]]; then
  echo "==> Generating custom docs: ${MISSING_CUSTOM[*]}"
  for slug in "${MISSING_CUSTOM[@]}"; do
    echo "    -> $slug"
    docker run --rm \
      -v "$REPO_DIR:/devdocs" \
      -v "$VOLUME_NAME:/devdocs/public/docs" \
      "$IMAGE_NAME" \
      bundle exec thor docs:generate "$slug" --force
  done
fi

echo "==> Rebuilding manifest and icon spritesheet..."
docker run --rm \
  -v "$REPO_DIR:/devdocs" \
  -v "$VOLUME_NAME:/devdocs/public/docs" \
  "$IMAGE_NAME" \
  sh -c 'bundle exec thor docs:manifest && bundle exec thor sprites:generate'

echo "==> Starting container $CONTAINER_NAME on http://localhost:$PORT/..."
docker stop "$CONTAINER_NAME" >/dev/null 2>&1 || true
docker run -d --rm \
  --name "$CONTAINER_NAME" \
  -p "$PORT:9292" \
  -v "$REPO_DIR:/devdocs" \
  -v "$VOLUME_NAME:/devdocs/public/docs" \
  "$IMAGE_NAME" >/dev/null

for i in $(seq 1 20); do
  if curl -fsS "http://127.0.0.1:$PORT/docs/docs.json" >/dev/null 2>&1; then
    break
  fi
  sleep 1
done

TOTAL_DOCS="$(docker run --rm -v "$VOLUME_NAME:/store:ro" "$IMAGE_NAME" \
  ruby -rjson -e 'puts JSON.parse(File.read("/store/docs.json")).size')"
echo "==> Done! Serving $TOTAL_DOCS docs at http://localhost:$PORT/"
