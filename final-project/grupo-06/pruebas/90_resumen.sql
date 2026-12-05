-- Proyecto 2 · Grupo 6 — Resumen de resultados de pruebas (lectura del esquema pruebas)
\set ON_ERROR_STOP on
\encoding UTF8
\echo '================ RESUMEN POR BLOQUE ================'
SELECT bloque, count(*) AS pruebas, count(*) FILTER (WHERE ok) AS pasan, count(*) FILTER (WHERE NOT ok) AS fallan
  FROM pruebas.resultado GROUP BY bloque ORDER BY min(orden);
\echo '================ POR CATEGORÍA Y TIPO ================'
SELECT categoria, tipo, count(*) AS pruebas, count(*) FILTER (WHERE ok) AS pasan
  FROM pruebas.resultado GROUP BY 1, 2 ORDER BY 1, 2;
\echo '================ PRUEBAS QUE FALLAN (debe estar vacío) ================'
SELECT id, descripcion, esperado, observado FROM pruebas.resultado WHERE NOT ok ORDER BY orden;
\echo '================ DETALLE ================'
SELECT id, tipo, regla, descripcion, esperado, left(observado, 200) AS observado, CASE WHEN ok THEN 'PASA' ELSE 'FALLA' END AS conclusion
  FROM pruebas.resultado ORDER BY orden;
