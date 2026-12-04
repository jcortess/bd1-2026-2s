BEGIN;
SET LOCAL search_path=clinica,pg_catalog;
SET LOCAL ROLE clinica_operador;
DO $$ DECLARE s text; n integer:=0; BEGIN
 FOREACH s IN ARRAY ARRAY[
  'INSERT INTO clinica.persona VALUES(999999,''Otro'',''FICT-X'',''X'',NULL,''X'',NULL)',
  'UPDATE clinica.cita SET estado_actual=''Atendida'' WHERE id_cita=9001',
  'DELETE FROM clinica.historial_cambio_cita WHERE id_cita=9001',
  'TRUNCATE clinica.observacion_clinica',
  'SELECT clinica.preparar_actor(3001,''Suplantar ruta'')',
  'CREATE TABLE clinica.objeto_no_permitido(id integer)'
 ] LOOP
  BEGIN EXECUTE s; RAISE EXCEPTION 'Ruta indebidamente habilitada: %',s;
  EXCEPTION WHEN insufficient_privilege THEN
   n:=n+1; RAISE NOTICE 'PERMISO rechazado [%]: %',SQLSTATE,s;
  END;
 END LOOP;
 IF n<>6 THEN RAISE EXCEPTION 'Faltan rechazos de permisos'; END IF;
END $$;
-- La misma sesion SI puede crear una cita mediante la operacion autorizada.
SELECT fn_programar_cita(9399,100249,1,100249,'2027-02-04 09:00',30,'Ruta publica permitida',3001,200317);
SET CONSTRAINTS ALL IMMEDIATE;
DO $$ BEGIN IF NOT EXISTS(SELECT FROM cita WHERE id_cita=9399 AND id_medico=200317) THEN
 RAISE EXCEPTION 'Ruta publica no produjo la cita'; END IF; END $$;
SELECT current_user,id_cita,id_medico,estado_actual FROM cita WHERE id_cita=9399;
ROLLBACK;
