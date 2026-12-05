-- Mantener abierta la matrícula mientras la sesión B solicita reducir el cupo.
SET application_name = 'g03-p01-cupo-a';
BEGIN;
SELECT * FROM public.uh_resolver_matricula(74105, 7018, 7404, '2026-09-24 09:00-06');
