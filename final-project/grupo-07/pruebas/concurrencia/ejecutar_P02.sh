#!/usr/bin/env bash
# =====================================================================
# ejecutar_P02.sh · concurrencia G07-P02 con dos sesiones psql reales
# Uso: ./ejecutar_P02.sh <base>     (por defecto: nexo_g07)
# Lanza la sesión 1 en segundo plano, espera 1 s y lanza la sesión 2
# mientras la 1 mantiene su transacción abierta. Guarda la salida de cada
# sesión en evidencias/concurrencia/.
# =====================================================================
set -u
DB="${1:-nexo_g07}"
DIR="$(cd "$(dirname "$0")" && pwd)"
OUT="$DIR/../../evidencias/concurrencia"
mkdir -p "$OUT"

psql -X -d "$DB" -f "$DIR/P02_preparar.sql"  > "$OUT/P02_0_preparar.txt" 2>&1
psql -X -d "$DB" -f "$DIR/P02_sesion_1.sql"  > "$OUT/P02_1_sesion1.txt" 2>&1 &
PID1=$!
sleep 1
psql -X -d "$DB" -f "$DIR/P02_sesion_2.sql"  > "$OUT/P02_2_sesion2.txt" 2>&1
wait "$PID1"
psql -X -d "$DB" -f "$DIR/P02_verificar.sql" > "$OUT/P02_3_verificar.txt" 2>&1
echo "Salidas en $OUT"
