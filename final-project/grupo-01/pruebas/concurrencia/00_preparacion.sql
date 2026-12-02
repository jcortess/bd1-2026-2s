-- Ejecutar una vez por base nueva, antes de abrir las sesiones A/B.
BEGIN;
SET LOCAL search_path=clinica,pg_catalog;
SELECT fn_programar_cita(9221,100245,1,100245,'2027-01-22 09:00',30,'Revision concurrente',3001,200317);
SELECT fn_programar_cita(9231,100245,1,100245,'2027-01-23 08:00',30,'Destino A',3001,200317);
SELECT fn_programar_cita(9232,100246,1,100246,'2027-01-23 08:00',30,'Destino B',3001,200318);
SELECT fn_programar_cita(9241,100245,1,100245,'2027-01-24 09:00',30,'Doble atencion',3001,200317);
SELECT fn_registrar_llegada(9241,0,'2027-01-24 09:00',3001);
SELECT fn_programar_cita(9251,100245,1,100245,'2027-01-25 09:00',30,'Cancelar contra atencion',3001,200317);
SELECT fn_registrar_llegada(9251,0,'2027-01-25 09:00',3001);
SELECT fn_programar_cita(9261,100245,1,100245,'2027-01-26 09:00',30,'Atencion contra cancelar',3001,200317);
SELECT fn_registrar_llegada(9261,0,'2027-01-26 09:00',3001);
COMMIT;
