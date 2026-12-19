#!/usr/bin/env bash
# One-time setup: creates .env and random secrets (never overwrites existing ones).
# usage: ./scripts/init.sh <domain> <letsencrypt-email> [image]
#        ./scripts/init.sh notes.example.org me@example.org ghcr.io/devops-fri-yy/sk-xy-app:latest
set -euo pipefail
cd "$(dirname "$0")/.."

if [ ! -f .env ]; then
  DOMAIN="${1:?usage: init.sh <domain> <email> [image]}"
  EMAIL="${2:?usage: init.sh <domain> <email> [image]}"
  cp .env.example .env
  sed -i "s|^DOMAIN=.*|DOMAIN=$DOMAIN|; s|^LE_EMAIL=.*|LE_EMAIL=$EMAIL|" .env
  if [ -n "${3:-}" ]; then sed -i "s|^APP_IMAGE=.*|APP_IMAGE=$3|" .env; fi
  echo "created .env"
fi

umask 077
mkdir -p secrets
chmod 700 secrets          # only your user can list/read the directory on the host
gen() { [ -f "secrets/$1" ] || { openssl rand -hex "$2" > "secrets/$1"; echo "generated secrets/$1"; }; }
gen db_password 16
gen redis_password 16
gen app_secret_key 32
gen app_admin_password 12
gen grafana_admin_password 12
gen prometheus_password 12

# Traefik basic-auth file for /prometheus/ (apr1 hash, user "prometheus")
if [ ! -f secrets/prometheus.htpasswd ]; then
  printf 'prometheus:%s\n' "$(openssl passwd -apr1 "$(cat secrets/prometheus_password)")" > secrets/prometheus.htpasswd
fi
# Containers run as different users (postgres, grafana, nobody...) and must be able to read the
# mounted files; the 700 directory above keeps other host users out.
chmod 444 secrets/*

cat <<MSG

Done. Next:  docker compose up -d
Logins (kept in ./secrets, never in git):
  app admin   : admin / $(cat secrets/app_admin_password)
  grafana     : admin / $(cat secrets/grafana_admin_password)
  prometheus  : prometheus / $(cat secrets/prometheus_password)
MSG
