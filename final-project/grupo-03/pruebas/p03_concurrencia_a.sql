-- Sesión A. Mantener abierta esta transacción hasta observar el bloqueo de B.
SET application_name = 'g03-p03-a';
BEGIN;
SELECT public.uh_promover_espera(7307, '2026-10-02 10:00-06') AS promovida;
