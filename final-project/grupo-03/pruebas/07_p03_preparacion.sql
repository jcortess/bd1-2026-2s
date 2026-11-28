-- Partir de la instalación 01–07 y de 04_p02_preparacion.sql en una base nueva.
BEGIN;
INSERT INTO ventana_periodo VALUES
    (730, 702, 'modificacion', '2026-09-27 00:00-06', '2026-09-30 00:00-06'),
    (731, 702, 'retiro', '2026-10-02 00:00-06', '2026-10-10 00:00-06');

INSERT INTO grupo VALUES
    (7301, 11, 'UH-PROG1', 702, 2, 1, 'virtual', 'cerrada'),
    (7302, 12, 'UH-PROG1', 702, 2, 1, 'virtual', 'cerrada'),
    (7303, 13, 'UH-PROG1', 702, 2, 1, 'virtual', 'cerrada'),
    (7304, 14, 'UH-PROG1', 702, 2, 2, 'virtual', 'cerrada'),
    (7305, 15, 'UH-PROG1', 702, 2, 2, 'virtual', 'cerrada'),
    (7306, 16, 'UH-EST1',  702, 2, 3, 'virtual', 'cerrada'),
    (7307, 17, 'UH-EST1',  702, 2, 1, 'virtual', 'cerrada'),
    (7308, 18, 'UH-MAT1',  702, 2, 1, 'virtual', 'cerrada');

INSERT INTO bloque_horario VALUES
    (7301, 7301, 1, '08:00', '09:00', FALSE, NULL),
    (7302, 7302, 1, '10:00', '11:00', FALSE, NULL),
    (7303, 7303, 1, '12:00', '13:00', FALSE, NULL),
    (7304, 7304, 1, '14:00', '15:00', FALSE, NULL),
    (7305, 7305, 1, '16:00', '17:00', FALSE, NULL),
    (7306, 7306, 1, '14:00', '15:00', FALSE, NULL),
    (7307, 7307, 1, '18:00', '19:00', FALSE, NULL),
    (7308, 7308, 1, '20:00', '21:00', FALSE, NULL);

INSERT INTO grupo_docente
SELECT id_grupo, 2, 'responsable' FROM grupo WHERE id_grupo BETWEEN 7301 AND 7308;
SET LOCAL universidad.autorizador = '1';
SET LOCAL universidad.motivo = 'Preparación de oferta ficticia para G03-P03.';
SET LOCAL universidad.instante_efectivo = '2026-09-23 10:00-06';
UPDATE grupo SET estado_oferta = 'abierta' WHERE id_grupo BETWEEN 7301 AND 7308;

SELECT * FROM public.uh_resolver_matricula(73011, 7014, 7301, '2026-09-24 08:00-06');
SELECT * FROM public.uh_resolver_matricula(73012, 7015, 7301, '2026-09-24 09:00-06');
SELECT * FROM public.uh_resolver_matricula(73013, 7016, 7301, '2026-09-24 09:00-06');

SELECT * FROM public.uh_resolver_matricula(73021, 7017, 7302, '2026-09-24 08:00-06');
SELECT * FROM public.uh_resolver_matricula(73031, 7018, 7303, '2026-09-24 08:00-06');
SELECT * FROM public.uh_resolver_matricula(73061, 7017, 7306, '2026-09-24 08:00-06');

SELECT * FROM public.uh_resolver_matricula(73071, 7014, 7307, '2026-09-24 08:00-06');
SELECT * FROM public.uh_resolver_matricula(73072, 7016, 7307, '2026-09-24 09:00-06');
SELECT * FROM public.uh_resolver_matricula(73073, 7018, 7307, '2026-09-24 09:00-06');

SELECT * FROM public.uh_resolver_matricula(73081, 7011, 7308, '2026-09-24 08:00-06');
SELECT * FROM public.uh_resolver_matricula(73082, 7012, 7308, '2026-09-24 09:00-06');
UPDATE admision SET activa = FALSE WHERE id_admision IN (7012, 7015);
COMMIT;
