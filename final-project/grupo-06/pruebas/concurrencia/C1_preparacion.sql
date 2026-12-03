-- Proyecto 2 · Grupo 6 · Concurrencia C1 — Dos sesiones confirman la última Suite (20–22 dic)
-- PREPARACIÓN (secuencial, una sola sesión), antes de las sesiones A y B.
\set ON_ERROR_STOP on
\encoding UTF8
SET search_path TO hotel, public;
SET pruebas.bloque = 'concurrencia';
DO $$ BEGIN
  IF (SELECT libres FROM fn_disponibilidad('2026-12-20','2026-12-21') WHERE categoria='Suite') <> 1 THEN
    RAISE EXCEPTION 'Precondición: debe quedar exactamente 1 Suite libre el 20 dic (ejecute antes 20_aceptacion.sql en una base nueva)';
  END IF; END $$;
SELECT * FROM fn_disponibilidad('2026-12-20','2026-12-22') WHERE categoria='Suite';
