#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/../.." && pwd)
cd "$root"

mode=${1:-}
sha=$(git rev-parse HEAD)
context="$root/leaf-whatsapp-connector"

build_and_push() {
  image=$1
  docker build -f "$context/Dockerfile" -t "${image}:latest" -t "${image}:${sha}" "$context"
  docker push "${image}:latest"
  docker push "${image}:${sha}"
  printf '%s\n' "${image}:${sha}"
}

case "$mode" in
  local)
    build_and_push "localhost:5000/leaf-whatsapp-connector"
    ;;
  remote)
    if [[ -z "${LEAF_REGISTRY:-}" ]]; then
      echo "LEAF_REGISTRY is required" >&2
      exit 1
    fi
    if [[ -z "${LEAF_REGISTRY_USER:-}" || -z "${LEAF_REGISTRY_PASSWORD:-}" ]]; then
      echo "LEAF_REGISTRY_USER and LEAF_REGISTRY_PASSWORD are required" >&2
      exit 1
    fi
    printf '%s' "$LEAF_REGISTRY_PASSWORD" | docker login "$LEAF_REGISTRY" --username "$LEAF_REGISTRY_USER" --password-stdin
    build_and_push "${LEAF_REGISTRY%/}/leaf-whatsapp-connector"
    ;;
  *)
    echo "usage: bash custom/bin/publish-connector-image.sh local|remote" >&2
    exit 1
    ;;
esac
