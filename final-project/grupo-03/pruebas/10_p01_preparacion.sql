-- Preparación sobre una base nueva con 01–08 y 04_p02_preparacion.sql.
BEGIN;
INSERT INTO public.periodo_academico VALUES
    (801, 'P01-OFERTA', DATE '2026-10-01', DATE '2026-11-15');

SELECT public.uh_registrar_ventanas_periodo(801, '[
    {"id_ventana":801,"tipo_ventana":"matricula","inicio":"2026-09-24 00:00-06","fin":"2026-09-27 00:00-06"},
    {"id_ventana":802,"tipo_ventana":"modificacion","inicio":"2026-09-27 00:00-06","fin":"2026-09-30 00:00-06"},
    {"id_ventana":803,"tipo_ventana":"retiro","inicio":"2026-10-02 00:00-06","fin":"2026-10-10 00:00-06"}
]');
COMMIT;
