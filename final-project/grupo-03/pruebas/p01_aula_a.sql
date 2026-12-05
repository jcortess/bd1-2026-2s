-- Mantener abierta esta transacción hasta observar a la sesión B.
SET application_name = 'g03-p01-aula-a';
BEGIN;
SELECT public.uh_publicar_grupo(7409, 49, 'UH-PROG1', 801, 2, 2, 'presencial', 1, NULL, '[
    {"id_bloque":74091,"dia_semana":1,"hora_inicio":"16:00","hora_fin":"17:00","es_presencial":true,"id_espacio":2}
]', 1, 'Reserva concurrente A', '2026-09-23 16:00-06');
