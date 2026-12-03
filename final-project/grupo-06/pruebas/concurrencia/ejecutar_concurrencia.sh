#!/usr/bin/env bash
# Proyecto 2 · Grupo 6 — Ejecuta las 6 demostraciones de concurrencia con dos sesiones
# reales (A y B) y guarda las salidas en $OUT (por defecto evidencias/concurrencia_salida/).
# Uso (Linux/macOS, desde grupo-06/):  bash pruebas/concurrencia/ejecutar_concurrencia.sh
# Variables opcionales: PGUSER, PGPORT, PGHOST (psql las usa). Base: hotel_mirador_p2.
# En Windows, ejecute los mismos archivos a mano en dos ventanas (ver pruebas/Pruebas.md).
set -uo pipefail
cd "$(dirname "$0")/../.."
DB=hotel_mirador_p2
OUT=${OUT:-evidencias/concurrencia_salida}; mkdir -p "$OUT"
for C in C1 C2 C3 C4 C5 C6; do
  echo "== $C =="
  D=pruebas/concurrencia
  [ -f "$D/${C}_preparacion.sql" ] && psql -X -d $DB -f "$D/${C}_preparacion.sql" > "$OUT/${C}_preparacion.txt" 2>&1
  # A espera en \prompt; se le envía Enter 4 s después (B ya está bloqueada a esa hora)
  ( sleep 4; echo ) | psql -X -d $DB -f "$D/${C}_sesion_A.sql" > "$OUT/${C}_sesion_A.txt" 2>&1 &
  PID_A=$!
  sleep 1.5
  psql -X -d $DB -f "$D/${C}_sesion_B.sql" > "$OUT/${C}_sesion_B.txt" 2>&1
  wait $PID_A || true
  psql -X -d $DB -f "$D/${C}_verificacion.sql" > "$OUT/${C}_verificacion.txt" 2>&1
  grep -E "^ $C-" "$OUT/${C}_verificacion.txt" || true
done
