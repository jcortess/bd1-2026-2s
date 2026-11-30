#!/usr/bin/env bash

# PROYECTO FINAL - TALLER RUTA 27
# Grupo 02
# Instalacion del modelo completo en PostgreSQL.

set -euo pipefail

cd "$(dirname "$0")"

CONTENEDOR="${1:-bd1-semana09}"
BASE="${2:-taller_ruta27_validacion}"

# Evitar instalar sobre bases utilizadas anteriormente.

if [[ "$BASE" != taller_ruta27_* ]]; then
    echo "Nombre de base no permitido."
    exit 1
fi

if [[ "$BASE" == "taller_ruta27_final" ]]; then
    echo "No se permite sobrescribir la base de trabajo."
    exit 1
fi

if [[ ! "$BASE" =~ ^[a-z0-9_]+$ ]]; then
    echo "Nombre de base invalido."
    exit 1
fi

echo "Contenedor: $CONTENEDOR"
echo "Base de datos: $BASE"

# Comprobar disponibilidad de PostgreSQL.

docker exec "$CONTENEDOR" pg_isready

# Crear una base independiente.
# Si ya existe, el programa se detiene.

docker exec "$CONTENEDOR" sh -c \
    'createdb -U "${POSTGRES_USER:-postgres}" "$1"' \
    sh "$BASE"

# Orden de instalacion segun las dependencias.

ARCHIVOS=(
    "sql/01_esquema.sql"
    "sql/01b_propuestas_labores.sql"
    "sql/01c_modelo_complementario.sql"
    "sql/07_estados_promesas.sql"
    "sql/05_propuestas_autorizaciones.sql"
    "sql/06_ejecucion_tecnica.sql"
    "sql/08_validaciones_integridad.sql"
    "sql/09_validaciones_complementarias.sql"
    "sql/11_integridad_final.sql"
    "sql/02_datos.sql"
    "sql/04_rutinas.sql"
    "sql/10_permisos.sql"
    "sql/12_ajustes_finales.sql"
    "sql/13_proteccion_historica.sql"
)

# Ejecutar los archivos en una sola transaccion.
# Si un archivo falla, se revierten los cambios SQL.

{
    for archivo in "${ARCHIVOS[@]}"
    do
        printf '\n\\echo Instalando %s\n' "$archivo"
        cat "$archivo"
        printf '\n'
    done
} | docker exec -i "$CONTENEDOR" sh -c \
    'psql -U "${POSTGRES_USER:-postgres}" -d "$1" -v ON_ERROR_STOP=1 --single-transaction -P pager=off -f -' \
    sh "$BASE"

echo "Instalacion completada correctamente."