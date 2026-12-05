#!/usr/bin/env bash
# =====================================================================
# ejecutar_P03.sh · concurrencia G07-P03 con tres sesiones psql reales
# Uso: ./ejecutar_P03.sh <base>     (por defecto: nexo_g07)
# Lanza la sesión 1 en segundo plano; 1 s después, la 2 (misma persona)
# y la 3 (misma actividad) a la vez, mientras la 1 retiene su transacción.
# Guarda la salida de cada sesión en evidencias/concurrencia/.
# =====================================================================
set -u
DB="${1:-nexo_g07}"
DIR="$(cd "$(dirname "$0")" && pwd)"
OUT="$DIR/../../evidencias/concurrencia"
mkdir -p "$OUT"

psql -X -d "$DB" -f "$DIR/P03_preparar.sql"  > "$OUT/P03_0_preparar.txt" 2>&1
psql -X -d "$DB" -f "$DIR/P03_sesion_1.sql"  > "$OUT/P03_1_sesion1.txt" 2>&1 &
PID1=$!
sleep 1
psql -X -d "$DB" -f "$DIR/P03_sesion_2.sql"  > "$OUT/P03_2_sesion2.txt" 2>&1 &
PID2=$!
psql -X -d "$DB" -f "$DIR/P03_sesion_3.sql"  > "$OUT/P03_3_sesion3.txt" 2>&1
wait "$PID1" "$PID2"
psql -X -d "$DB" -f "$DIR/P03_verificar.sql" > "$OUT/P03_4_verificar.txt" 2>&1
echo "Salidas en $OUT"
