-- Ejecutar como administrador SOLO en el contenedor de pruebas nuevo.
-- El rol compartido no autentica individuos: el actor es una referencia del negocio.
BEGIN;
DO $$ BEGIN
 IF NOT EXISTS(SELECT FROM pg_roles WHERE rolname='clinica_operador') THEN
  CREATE ROLE clinica_operador NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION;
 END IF;
END $$;
GRANT USAGE ON SCHEMA clinica TO clinica_operador;
GRANT SELECT ON ALL TABLES IN SCHEMA clinica TO clinica_operador;
REVOKE INSERT,UPDATE,DELETE,TRUNCATE,REFERENCES,TRIGGER ON ALL TABLES IN SCHEMA clinica FROM clinica_operador;
DO $$ DECLARE f record; BEGIN
 FOR f IN SELECT p.oid::regprocedure AS firma FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
 WHERE n.nspname='clinica' AND p.proname IN ('fn_programar_cita','fn_asignar_medico','fn_reprogramar_cita',
  'fn_cambiar_estado_cita','fn_registrar_llegada','fn_registrar_consulta') LOOP
  EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO clinica_operador',f.firma);
 END LOOP;
END $$;
COMMIT;
