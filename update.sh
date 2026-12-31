#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IMAGE_NAME="${DEVDOCS_IMAGE:-devdocs-dev}"
CONTAINER_NAME="${DEVDOCS_CONTAINER:-devdocs-all}"
VOLUME_NAME="${DEVDOCS_VOLUME:-devdocs-store}"
PORT="${PORT:-9292}"

UPDATE_GIT=true
UPDATE_OFFICIAL=true
UPDATE_CUSTOM=false
UPDATE_ALL=false
REBUILD_IMAGE=false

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

Update repository, official docs, and optionally re-scrape custom docs,
then rebuild manifest/sprites and restart $CONTAINER_NAME.

Options:
  --custom         Also check updates and re-scrape all 15 custom docs (--fresh)
  --custom-only    Only re-scrape custom docs (skip git pull and official download)
  --all            Update ALL official DevDocs packages (880+ docs)
  --no-git         Skip git pull
  --rebuild-image  Rebuild Docker image ($IMAGE_NAME) from Dockerfile.dev
  --port PORT      Host port to expose (default: $PORT)
  -h, --help       Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --custom) UPDATE_CUSTOM=true; shift ;;
    --custom-only) UPDATE_GIT=false; UPDATE_OFFICIAL=false; UPDATE_CUSTOM=true; shift ;;
    --all) UPDATE_ALL=true; shift ;;
    --no-git) UPDATE_GIT=false; shift ;;
    --rebuild-image) REBUILD_IMAGE=true; shift ;;
    --port) PORT="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage; exit 1 ;;
  esac
done

if [[ "$UPDATE_GIT" == "true" ]]; then
  echo "==> Pulling latest commits from origin..."
  git -C "$REPO_DIR" pull --ff-only origin main
fi

if [[ "$REBUILD_IMAGE" == "true" ]] || ! docker image inspect "$IMAGE_NAME" >/dev/null 2>&1; then
  echo "==> Building Docker image: $IMAGE_NAME..."
  docker build -f "$REPO_DIR/Dockerfile.dev" -t "$IMAGE_NAME" "$REPO_DIR"
fi

docker volume create "$VOLUME_NAME" >/dev/null

CUSTOM_CSV="$(IFS=,; echo "${CUSTOM_DOCS[*]}")"
OFFICIAL_CSV="$(IFS=,; echo "${OFFICIAL_DOCS[*]}")"

if [[ "$UPDATE_OFFICIAL" == "true" ]]; then
  DL_ARGS=("--force" "--skip=$CUSTOM_CSV")
  if [[ "$UPDATE_ALL" == "false" ]]; then
    DL_ARGS+=("--only=$OFFICIAL_CSV")
    echo "==> Updating 20 curated official docs in $VOLUME_NAME..."
  else
    echo "==> Updating ALL official DevDocs packages in $VOLUME_NAME..."
  fi
  docker run --rm \
    -v "$REPO_DIR:/devdocs" \
    -v "$VOLUME_NAME:/devdocs/public/docs" \
    "$IMAGE_NAME" \
    bundle exec ruby /devdocs/download_official.rb "${DL_ARGS[@]}"
fi

if [[ "$UPDATE_CUSTOM" == "true" ]]; then
  echo "==> Checking custom docs for upstream updates..."
  docker run --rm \
    -v "$REPO_DIR:/devdocs" \
    -v "$VOLUME_NAME:/devdocs/public/docs" \
    "$IMAGE_NAME" \
    bundle exec thor updates:check "${CUSTOM_DOCS[@]}" || true

  echo "==> Re-scraping custom docs (--force --fresh)..."
  for slug in "${CUSTOM_DOCS[@]}"; do
    echo "    -> $slug"
    docker run --rm \
      -v "$REPO_DIR:/devdocs" \
      -v "$VOLUME_NAME:/devdocs/public/docs" \
      "$IMAGE_NAME" \
      bundle exec thor docs:generate "$slug" --force --fresh
  done
fi

echo "==> Rebuilding manifest and icon spritesheet..."
docker run --rm \
  -v "$REPO_DIR:/devdocs" \
  -v "$VOLUME_NAME:/devdocs/public/docs" \
  "$IMAGE_NAME" \
  sh -c 'bundle exec thor docs:manifest && bundle exec thor sprites:generate'

echo "==> Restarting $CONTAINER_NAME on http://localhost:$PORT/..."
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
echo "==> Updated! Serving $TOTAL_DOCS docs at http://localhost:$PORT/"
