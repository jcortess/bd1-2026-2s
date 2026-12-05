#!/bin/sh
set -eu

psql -X -v ON_ERROR_STOP=1 \
  --username "$POSTGRES_USER" \
  --dbname "$POSTGRES_DB" \
  --set=app_password="$APP_DB_PASSWORD" <<'SQL'
CREATE ROLE grupo04
  LOGIN
  NOSUPERUSER
  NOCREATEDB
  NOCREATEROLE
  PASSWORD :'app_password';
CREATE DATABASE alquileres OWNER grupo04;
SQL

for script in /grupo04-sql/*.sql; do
  psql -X -v ON_ERROR_STOP=1 \
    --username grupo04 \
    --dbname alquileres \
    --file "$script"
done
