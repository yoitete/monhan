#!/bin/sh
# Run from the repository root with: sh docker/setup.sh
set -eu
cd "$(dirname "$0")/.."
umask 077

if [ ! -f .env ]; then
    cp .env.example .env
fi
if grep -qx 'APP_KEY=' .env; then
    key=$(openssl rand -base64 32)
    tmp=$(mktemp)
    trap 'rm -f "$tmp"' EXIT
    sed "s|^APP_KEY=$|APP_KEY=base64:$key|" .env > "$tmp"
    cat "$tmp" > .env
fi
if ! grep -q '^DOCKER_DB_PASSWORD=' .env; then
    password=$(openssl rand -hex 24)
    printf '\nDOCKER_DB_PASSWORD=%s\n' "$password" >> .env
fi

docker compose up -d --build --wait db app
docker compose exec -T app composer install --no-interaction --prefer-dist
docker compose exec -T app php artisan migrate --no-interaction
docker compose up -d --wait web
