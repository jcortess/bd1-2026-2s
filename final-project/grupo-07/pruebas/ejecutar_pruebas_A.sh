#!/usr/bin/env bash
# =====================================================================
# ejecutar_pruebas_A.sh · Persona A · corre todas las pruebas de A
# Uso: ./ejecutar_pruebas_A.sh <base>      (por defecto: nexo_g07)
# Precondición: la base ya tiene cargados los scripts de sql/ en orden.
# Cada guion abre su propia sesión; las salidas quedan en evidencias/A/ y el
# resumen en evidencias/A_resultados.md.
#   1. A_P01_aceptacion.sql      confirma (COMMIT) los casos de G07-P01
#   2. A_P01_lectura_posterior   sesión NUEVA: lee lo confirmado (tras el 1)
#   3. A_integridad.sql          integridad de las 17 relaciones (ROLLBACK)
#   4. A_finanzas_reutilizado    rutinas del Lab03 (ROLLBACK)
#   5. A_permisos.sql            rol nexo_operador (ROLLBACK)
#   6. concurrencia/ejecutar_P01 dos sesiones reales sobre la misma solicitud
# =====================================================================
set -u
DB="${1:-nexo_g07}"
DIR="$(cd "$(dirname "$0")" && pwd)"
OUT="$DIR/../evidencias/A"
mkdir -p "$OUT"
cd "$DIR"
psql -X -At -d "$DB" -c "SELECT version()" > "$OUT/version.txt" 2>&1 || { echo "No se puede conectar a la base $DB"; exit 1; }
# Guiones con tabla de resultados: salida CSV (la convierte resultados_a_md.py)
for s in A_P01_aceptacion A_integridad A_finanzas_reutilizado A_permisos; do
    psql -X --csv -d "$DB" -f "$s.sql" > "$OUT/$s.csv" 2>&1
    echo "$s: $(grep -A1 '^pruebas,pasan,fallan' "$OUT/$s.csv" | tail -1)  (pruebas,pasan,fallan)"
    [ "$s" = A_P01_aceptacion ] && psql -X -d "$DB" -f A_P01_lectura_posterior.sql > "$OUT/A_P01_lectura_posterior.txt" 2>&1
done
"$DIR/concurrencia/ejecutar_P01.sh" "$DB"
python3 "$DIR/resultados_a_md.py" "$OUT" > "$DIR/../evidencias/A_resultados.md" && echo "Resumen: evidencias/A_resultados.md"
