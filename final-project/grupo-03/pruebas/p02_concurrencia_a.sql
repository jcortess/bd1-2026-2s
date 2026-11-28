-- AC-G03-P02-04. En la sesión A, ejecutar primero. Deja la transacción abierta
-- deliberadamente para que B espere. Confirmarla después de observar el bloqueo.
SET application_name = 'g03-p02-a';
BEGIN;
SELECT * FROM public.uh_resolver_matricula(71101, 7016, 7029, '2026-09-25 13:00-06');
