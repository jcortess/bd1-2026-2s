-- Ejecutar una vez por base nueva. Estos resultados SE CONFIRMAN.
BEGIN;
SET LOCAL search_path=clinica,pg_catalog;
SET LOCAL ROLE clinica_operador;
SELECT fn_programar_cita(9301,100245,1,100245,'2027-02-01 09:00',30,'Persistencia nueva entrega',3001);
SELECT fn_asignar_medico(9301,0,200317,3001);
SELECT fn_reprogramar_cita(9301,1,'2027-02-02 09:00',45,200317,3002,'Primer cambio');
SELECT fn_reprogramar_cita(9301,2,'2027-02-02 09:00',45,200318,3001,'Cambio solo medico');
SELECT fn_registrar_llegada(9301,3,'2027-02-02 09:02',3001);
SELECT fn_registrar_consulta(5301,100245,200318,'2027-02-02 09:07','Atencion confirmada','Resumen ficticio persistente',3001,9301,4);
SELECT fn_registrar_consulta(5302,100245,200317,'2027-02-03 07:00','Urgencia confirmada','Mismo expediente, sin cita',3001);
SELECT fn_programar_cita(9302,100246,1,100246,'2027-02-01 10:00',30,'Solicitud que se cancela',3002);
SELECT fn_cambiar_estado_cita(9302,0,'Cancelada',3002,'Cancelacion persistida');
SELECT fn_programar_cita(9303,100249,2,100249,'2027-02-04 11:00',30,'Cita persistida sin medico',3001);
COMMIT;
