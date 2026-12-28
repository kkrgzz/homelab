#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "$0")"
target=/opt/dockge
stacks=/opt/stacks
compose=(sudo docker compose -f "$target/compose.yaml")

sudo docker compose -f ./compose.yaml config --quiet
sudo docker info --format 'Docker Engine {{.ServerVersion}}'
sudo test -S /var/run/docker.sock
for path in "$target" "$stacks"; do
    if sudo test -e "$path" || sudo test -L "$path"; then
        echo "Stopping because $path already exists. Review it before installing." >&2
        exit 1
    fi
done

sudo mkdir -m 0750 "$target" "$stacks"
sudo mkdir -m 0750 "$target/data"
sudo install -m 0640 compose.yaml "$target/compose.yaml"
"${compose[@]}" config --quiet
"${compose[@]}" up -d --wait --wait-timeout 120
"${compose[@]}" ps
"${compose[@]}" port dockge 5001
