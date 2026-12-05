#!/usr/bin/env bash
# =====================================================================
# ejecutar_pruebas_B.sh · Persona B · corre todas las pruebas de B
# Uso: ./ejecutar_pruebas_B.sh <base>      (por defecto: nexo_g07)
# Precondición: la base ya tiene cargados los scripts de sql/ en orden.
#   1. B_integridad_catalogo.sql    catálogo (ROLLBACK)
#   2. B_integridad_operativa.sql   reservas, cronograma y personal (ROLLBACK)
#   2b. B_integridad_complemento.sql categorías sin evidencia propia (ROLLBACK)
#   3. B_P02_aceptacion.sql         confirma (COMMIT) los casos de G07-P02
#   4. B_P02_lectura_posterior      sesión NUEVA: lee lo confirmado (tras el 3)
#   5. B_P03_aceptacion.sql         confirma (COMMIT) los casos de G07-P03
#   6. B_P03_lectura_posterior      sesión NUEVA: lee lo confirmado (tras el 5)
#   7. B_permisos.sql               rol nexo_operador (ROLLBACK)
#   8. concurrencia/ejecutar_P02    dos sesiones sobre el mismo espacio y recurso
#   9. concurrencia/ejecutar_P03    tres sesiones: misma persona y misma actividad
# Salidas en evidencias/B/ y evidencias/concurrencia/.
# =====================================================================
set -u
DB="${1:-nexo_g07}"
DIR="$(cd "$(dirname "$0")" && pwd)"
OUT="$DIR/../evidencias/B"
mkdir -p "$OUT"
cd "$DIR"
psql -X -At -d "$DB" -c "SELECT version()" > "$OUT/version.txt" 2>&1 || { echo "No se puede conectar a la base $DB"; exit 1; }
for s in B_integridad_catalogo B_integridad_operativa B_integridad_complemento B_P02_aceptacion B_P03_aceptacion B_permisos; do
    psql -X --csv -d "$DB" -f "$s.sql" > "$OUT/$s.csv" 2>&1
    echo "$s: $(grep -A1 '^pruebas,pasan,fallan' "$OUT/$s.csv" | tail -1)  (pruebas,pasan,fallan)"
    case "$s" in B_P02_aceptacion|B_P03_aceptacion)
        l="${s%_aceptacion}_lectura_posterior"; psql -X -d "$DB" -f "$l.sql" > "$OUT/$l.txt" 2>&1;; esac
done
"$DIR/concurrencia/ejecutar_P02.sh" "$DB"
grep -q "G7E09" "$DIR/../evidencias/concurrencia/P02_2_sesion2.txt" && echo "concurrencia P02: la sesión 2 terminó con G7E09"
"$DIR/concurrencia/ejecutar_P03.sh" "$DB"
grep -q "G7E09" "$DIR/../evidencias/concurrencia/P03_2_sesion2.txt" && grep -q "G7E02" "$DIR/../evidencias/concurrencia/P03_3_sesion3.txt" \
    && echo "concurrencia P03: la sesión 2 terminó con G7E09 y la 3 con G7E02"
python3 "$DIR/resultados_b_md.py" "$OUT" > "$DIR/../evidencias/B_resultados.md" && echo "Resumen: evidencias/B_resultados.md"
