-- AC-G03-P02-04. Ejecutar en la sesión B mientras A mantiene abierta su transacción.
-- Tras el COMMIT manual de A, B debe registrar su solicitud en espera y confirmar.
SET application_name = 'g03-p02-b';
BEGIN;
SELECT * FROM public.uh_resolver_matricula(71102, 7017, 7029, '2026-09-25 13:00-06');
COMMIT;
