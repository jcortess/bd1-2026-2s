-- Datos ficticios. Los 5001-5003/7001-7004 son ANTECEDENTES de Lab03,
-- preparados para verificar continuidad; la aceptación utiliza otros IDs.
BEGIN;
SET LOCAL search_path=clinica,pg_catalog;
INSERT INTO persona VALUES
 (100245,'Cedula','FICT-P01','Ana',NULL,'Robles',NULL),
 (100246,'DIMEX','FICT-P02','Luis',NULL,'Prado',NULL),
 (100247,'Otro','FICT-M01','Sol',NULL,'Luna',NULL),
 (100248,'Pasaporte','FICT-R01','Mar',NULL,'Luna',NULL),
 (100249,'Cedula','FICT-P03','Leo',NULL,'Pino',NULL),
 (200317,'Cedula','FICT-D01','Eva',NULL,'Rojas',NULL),
 (200318,'Cedula','FICT-D02','Ian',NULL,'Mora',NULL),
 (200319,'Cedula','FICT-D03','Paz',NULL,'Soto',NULL),
 (3001,'Cedula','FICT-A01','Ada',NULL,'Vega',NULL),
 (3002,'Cedula','FICT-A02','Noe',NULL,'Rios',NULL);
INSERT INTO medio_contacto VALUES
 (100245,'Telefono','FICT-0001'),(100245,'Correo','ana@example.invalid'),
 (100246,'Correo','luis@example.invalid'),(100248,'Correo','mar@example.invalid');
INSERT INTO paciente VALUES
 (100245,'1990-01-01',NULL),(100246,'1985-06-15','Dirección ficticia'),
 (100247,'2015-04-15',NULL),(100249,'2000-01-01',NULL);
INSERT INTO medico VALUES (200317,'FICT-MED-01','Activo'),(200318,'FICT-MED-02','Activo'),(200319,'FICT-MED-03','Activo');
INSERT INTO administrativo VALUES (3001,'REC-F01'),(3002,'REC-F02');
INSERT INTO responsable_paciente_nm VALUES (100247,100248,'2020-01-01','Tutor',NULL);
INSERT INTO especialidad VALUES (1,'Medicina general'),(2,'Pediatría');
INSERT INTO medico_especialidad_nm VALUES
 (200317,1,'2020-01-01',NULL),(200318,1,'2020-01-01',NULL),
 (200317,2,'2020-01-01',NULL),(200319,1,'2027-01-11','2027-01-15');
INSERT INTO disponibilidad_medico
 SELECT m.id_persona,d,'Habitual',d,'08:00'::time,'18:00'::time,NULL::date,NULL::date
 FROM medico m CROSS JOIN generate_series(1,7) d;
-- Ejemplo ficticio explícito de ausencia puntual; no es una política del caso.
INSERT INTO disponibilidad_medico VALUES (200318,8,'Ausencia',NULL,'12:00','13:00','2027-01-12','2027-01-12');
INSERT INTO diagnostico VALUES
 ('J00','Rinofaringitis aguda'),
 ('J06.9','Infección aguda de vías respiratorias superiores, no especificada'),
 ('R50.9','Fiebre, no especificada');
SELECT fn_programar_cita(9001,100245,1,100245,'2026-10-10 09:30',30,'Antecedente ficticio Lab03',3001,200317,'Confirmada');
SELECT fn_registrar_llegada(9001,0,'2026-10-10 09:30',3001);
SELECT fn_registrar_consulta(5001,100245,200317,'2026-10-10 09:35','Fiebre y dolor de garganta','Paciente con síntomas respiratorios leves.',3001,9001,1);
SELECT fn_registrar_consulta(5002,100246,200318,'2026-10-11 14:15','Dificultad respiratoria leve','Atención urgente por síntomas respiratorios.',3001);
SELECT fn_programar_cita(9002,100245,1,100245,'2026-10-13 11:00',30,'Antecedente de control Lab03',3001,200317,'Confirmada');
SELECT fn_registrar_llegada(9002,0,'2026-10-13 11:00',3001);
SELECT fn_registrar_consulta(5003,100245,200317,'2026-10-13 11:05','Control de síntomas respiratorios','Paciente presenta mejoría.',3001,9002,1);
SELECT fn_versionar_observacion(5001,1,0,'Paciente presenta temperatura de 38.5 grados.','2026-10-10 09:40');
SELECT fn_versionar_observacion(5001,1,1,'Se corrige la medición: temperatura de 38.2 grados.','2026-10-10 09:50');
SELECT fn_versionar_observacion(5001,2,0,'Paciente presenta irritación leve de garganta.','2026-10-10 09:55');
SELECT fn_versionar_observacion(5002,1,0,'Paciente presenta dificultad respiratoria leve.','2026-10-11 14:20');
SELECT fn_versionar_observacion(5003,1,0,'Paciente presenta mejoría de los síntomas.','2026-10-13 11:10');
INSERT INTO consulta_diagnostico_nm VALUES
 (5001,'J06.9','Principal','Confirmado'),(5001,'R50.9','Secundario','Confirmado'),
 (5002,'J06.9','Principal','Presuntivo'),(5003,'J00','Principal','Confirmado');
INSERT INTO tratamiento VALUES
 (7001,5001,NULL,'Medicamento','Pauta inicial ficticia.','2026-10-10','2026-10-12','Sustituido','1 unidad','Cada 8 horas',NULL),
 (7002,5001,7001,'Medicamento','Nueva pauta ficticia.','2026-10-11','2026-10-17','Iniciado','1 unidad','Cada 12 horas',NULL),
 (7003,5002,NULL,'Procedimiento','Dos controles ficticios.','2026-10-12','2026-10-15','Completado',NULL,NULL,2),
 (7004,5003,NULL,'Recomendación','Vigilancia ficticia de síntomas.','2026-10-13',NULL,'Iniciado',NULL,NULL,NULL);
INSERT INTO tratamiento_diagnostico_nm VALUES
 (7001,5001,'J06.9'),(7001,5001,'R50.9'),(7002,5001,'J06.9'),(7003,5002,'J06.9'),(7004,5003,'J00');
INSERT INTO recomendacion_seguimiento VALUES (8001,5001,'2027-01-18'),(8002,5002,NULL);
SET CONSTRAINTS ALL IMMEDIATE;
COMMIT;
