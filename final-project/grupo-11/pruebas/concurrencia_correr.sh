#!/bin/sh
# Lanza las sesiones A y B con el mismo instante de referencia t0 (dentro de 2 s).
# Uso: ./concurrencia_correr.sh <base_de_datos> [opciones de psql]
DB="$1"; shift
T0=$(python3 -c "import time; print(time.time() + 2)")
psql "$@" -d "$DB" -v t0="$T0" -f concurrencia_sesion_A.sql > sesion_A.log 2>&1 &
psql "$@" -d "$DB" -v t0="$T0" -f concurrencia_sesion_B.sql > sesion_B.log 2>&1 &
wait
echo "=== Sesion A ==="; cat sesion_A.log
echo "=== Sesion B ==="; cat sesion_B.log