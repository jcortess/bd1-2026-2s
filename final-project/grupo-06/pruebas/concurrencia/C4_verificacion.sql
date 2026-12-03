-- Proyecto 2 · Grupo 6 · Concurrencia C4 — Dos pagos al mismo pendiente
-- VERIFICACIÓN del estado final (ejecutar después de que A y B terminen).
\set ON_ERROR_STOP on
\encoding UTF8
SET search_path TO hotel, public;
SET pruebas.bloque = 'concurrencia';
CALL pruebas.comprobar('C4-V','pago, pago_cargo','AC-G06-P03-03','Estado final: el cargo quedó pagado una sola vez; no existe el segundo pago','C4-A y C4-B',
 $$SELECT c.aplicado=150000 AND c.pendiente=0 AND (SELECT count(*) FROM pago WHERE id_estancia=pruebas.v('e_c2'))=1,
          'cargo '||c.monto||': aplicado '||c.aplicado||', pendiente '||c.pendiente||'; pagos de la estancia: '||(SELECT count(*) FROM pago WHERE id_estancia=pruebas.v('e_c2'))
     FROM v_cargos c WHERE c.id_cargo=pruebas.v('cargo_c4')$$, 'aplicado 150 000 una vez; 1 pago', 'concurrencia');
SELECT id, ok, left(observado, 160) AS observado FROM pruebas.resultado WHERE id LIKE 'C4-%' ORDER BY id;
