-- Sesión B. A debe tener sin confirmar la adjudicación del último cupo.
SET application_name = 'g03-p03-b';
BEGIN;
SELECT public.uh_promover_espera(7307, '2026-10-02 10:00:01-06') AS promovida;
COMMIT;
