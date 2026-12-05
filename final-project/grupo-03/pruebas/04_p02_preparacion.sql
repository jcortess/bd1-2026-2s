-- Datos ficticios de P02. Ejecutar una vez en una base de pruebas con SQL 01–06.
BEGIN;
INSERT INTO periodo_academico VALUES
    (701, 'P02-ANTERIOR', DATE '2026-03-01', DATE '2026-04-30'),
    (702, 'P02-ACTUAL', DATE '2026-10-01', DATE '2026-11-15'),
    (703, 'P02-POSTERIOR', DATE '2027-01-20', DATE '2027-02-28');

INSERT INTO ventana_periodo VALUES
    (701, 701, 'matricula', '2026-02-24 00:00-06', '2026-02-27 00:00-06'),
    (702, 702, 'matricula', '2026-09-24 00:00-06', '2026-09-27 00:00-06'),
    (703, 703, 'matricula', '2027-01-15 00:00-06', '2027-01-19 00:00-06');

INSERT INTO estudiante (numero_institucional, nombre, primer_apellido)
SELECT 'UH-P02-' || n, 'Estudiante', 'Prueba' FROM generate_series(1, 8) n;

INSERT INTO contacto_estudiante
SELECT 7000 + n, 'UH-P02-' || n, 'correo', 'p02-' || n || '@example.test', TRUE
FROM generate_series(1, 8) n;

INSERT INTO admision
SELECT 7010 + n, 'UH-P02-' || n, 2, CASE WHEN n <= 3 THEN 201 ELSE 102 END,
       DATE '2026-01-01', 'regular', n <> 3
FROM generate_series(1, 8) n;

INSERT INTO grupo VALUES
    (7010, 1, 'UH-MAT1', 701, 2, 3, 'virtual', 'cerrada'),
    (7020, 1, 'UH-SIS1', 702, 2, 3, 'virtual', 'cerrada'),
    (7021, 1, 'UH-MAT1', 702, 2, 3, 'virtual', 'cerrada'),
    (7022, 1, 'UH-PROG2', 702, 2, 3, 'virtual', 'cerrada'),
    (7023, 1, 'UH-PROG1', 702, 2, 3, 'virtual', 'cerrada'),
    (7024, 1, 'UH-EST1', 702, 2, 3, 'virtual', 'cerrada'),
    (7025, 2, 'UH-PROG1', 702, 2, 3, 'virtual', 'cerrada'),
    (7026, 2, 'UH-PROG2', 702, 2, 0, 'virtual', 'cerrada'),
    (7027, 3, 'UH-PROG2', 702, 2, 2, 'virtual', 'cerrada'),
    (7028, 1, 'UH-RED1', 702, 2, 3, 'virtual', 'cerrada'),
    (7029, 3, 'UH-PROG1', 702, 2, 1, 'virtual', 'cerrada'),
    (7030, 1, 'UH-PROG1', 703, 2, 3, 'virtual', 'cerrada'),
    (7031, 4, 'UH-PROG1', 702, 2, 0, 'virtual', 'cerrada'),
    (7032, 2, 'UH-EST1', 702, 2, 3, 'virtual', 'cerrada');

INSERT INTO bloque_horario
SELECT id_grupo, id_grupo, 1,
       make_time(CASE id_grupo WHEN 7020 THEN 10 WHEN 7022 THEN 14
                      WHEN 7025 THEN 12 WHEN 7027 THEN 14
                      WHEN 7029 THEN 16 WHEN 7032 THEN 18 ELSE 8 END, 0, 0),
       make_time(CASE id_grupo WHEN 7020 THEN 11 WHEN 7022 THEN 15
                      WHEN 7025 THEN 13 WHEN 7027 THEN 15
                      WHEN 7029 THEN 17 WHEN 7032 THEN 19 ELSE 9 END, 0, 0),
       FALSE, NULL
FROM grupo WHERE id_grupo BETWEEN 7010 AND 7032;

INSERT INTO grupo_docente
SELECT id_grupo, 2, 'responsable' FROM grupo WHERE id_grupo BETWEEN 7010 AND 7032;

SET LOCAL universidad.autorizador = '1';
SET LOCAL universidad.motivo = 'Preparación de oferta ficticia para G03-P02.';
SET LOCAL universidad.instante_efectivo = '2026-02-23 10:00-06';
UPDATE grupo SET estado_oferta = 'abierta' WHERE id_grupo = 7010;

SET LOCAL universidad.instante_efectivo = '2026-09-23 10:00-06';
UPDATE grupo SET estado_oferta = 'abierta' WHERE id_periodo = 702 AND id_grupo <> 7028;

SET LOCAL universidad.instante_efectivo = '2027-01-14 10:00-06';
UPDATE grupo SET estado_oferta = 'abierta' WHERE id_grupo = 7030;
COMMIT;
