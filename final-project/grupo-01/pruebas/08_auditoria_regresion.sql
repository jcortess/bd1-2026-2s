-- Auditoria independiente: NULL no puede omitir la revision esperada.
-- Requisitos: esquema, rutinas corregidas y semilla. Ejecutar como propietario.
-- Todos los cambios se consultan y revierten; repetir sobre la misma semilla.
BEGIN;
SET LOCAL search_path=clinica,pg_catalog;
CREATE TEMP TABLE auditoria_resultados(id text PRIMARY KEY,esperado text,observado text,mensaje text,estado_igual boolean) ON COMMIT DROP;
CREATE FUNCTION pg_temp.estado_auditoria() RETURNS jsonb LANGUAGE sql AS $$
 SELECT jsonb_build_object(
  'citas',(SELECT jsonb_agg(to_jsonb(c) ORDER BY id_cita) FROM cita c),
  'historia',(SELECT jsonb_agg(to_jsonb(h) ORDER BY id_cita,consecutivo_cambio) FROM historial_cambio_cita h),
  'consultas',(SELECT jsonb_agg(to_jsonb(q) ORDER BY id_consulta) FROM consulta q),
  'notas',(SELECT jsonb_agg(to_jsonb(n) ORDER BY id_consulta,consecutivo_observacion,num_version) FROM observacion_clinica n))
$$;
CREATE FUNCTION pg_temp.rechazar_revision(p_id text,p_accion text,p_codigo text,p_fragmento text) RETURNS void LANGUAGE plpgsql AS $$
DECLARE previo jsonb; observado text:='00000'; mensaje text:=''; iguales boolean;
BEGIN
 previo:=pg_temp.estado_auditoria();
 BEGIN
  EXECUTE p_accion;
  SET CONSTRAINTS ALL IMMEDIATE;
 EXCEPTION WHEN OTHERS THEN
  observado:=SQLSTATE; mensaje:=SQLERRM;
 END;
 SET CONSTRAINTS ALL DEFERRED;
 iguales:=previo=pg_temp.estado_auditoria();
 IF observado<>p_codigo OR position(p_fragmento IN mensaje)=0 OR iguales IS DISTINCT FROM true THEN
  RAISE EXCEPTION 'Auditoria % fallo: SQLSTATE %, mensaje %, estado igual %',p_id,observado,mensaje,iguales;
 END IF;
 INSERT INTO auditoria_resultados VALUES(p_id,p_codigo,observado,mensaje,iguales);
END $$;

SELECT fn_programar_cita(9801,100249,1,100249,'2027-02-01 10:00',30,'Auditoria revision nula',3001,200317);
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;
SELECT pg_temp.rechazar_revision('A01','SELECT fn_asignar_medico(9801,NULL,200318,3001)','40001','desactualizada');
SELECT pg_temp.rechazar_revision('A02','SELECT fn_reprogramar_cita(9801,NULL,''2027-02-01 11:00'',30,200318,3001,''Auditoria'')','40001','desactualizada');
SELECT pg_temp.rechazar_revision('A03','SELECT fn_cambiar_estado_cita(9801,NULL,''Cancelada'',3001,''Auditoria'')','40001','desactualizada');
SELECT pg_temp.rechazar_revision('A04','SELECT fn_registrar_llegada(9801,NULL,''2027-02-01 10:00'',3001)','40001','desactualizada');
SELECT pg_temp.rechazar_revision('A05','SELECT fn_versionar_observacion(5001,1,NULL,''Revision omitida'',''2026-10-10 10:00'')','40001','desactualizada');
-- Esta ruta ya exigia revision no nula: se conserva ese rechazo especifico.
SELECT pg_temp.rechazar_revision('A06','SELECT fn_registrar_consulta(5801,100249,200317,''2027-02-01 10:05'',''Auditoria'',''Resumen'',3001,9801,NULL)','23514','Debe indicar');

-- Controles positivos y de revision antigua: el cambio valido sigue disponible.
SELECT fn_asignar_medico(9801,0,200318,3001);
SELECT fn_versionar_observacion(5001,1,2,'Correccion con revision conocida','2026-10-10 10:00');
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;
SELECT pg_temp.rechazar_revision('A07','SELECT fn_asignar_medico(9801,0,200317,3001)','40001','desactualizada');
SELECT pg_temp.rechazar_revision('A08','SELECT fn_versionar_observacion(5001,1,2,''Revision antigua'',''2026-10-10 10:01'')','40001','desactualizada');
DO $$ BEGIN
 IF NOT EXISTS(SELECT FROM cita WHERE id_cita=9801 AND revision=1 AND id_medico=200318)
  OR (SELECT count(*) FROM historial_cambio_cita WHERE id_cita=9801)<>2
  OR NOT EXISTS(SELECT FROM observacion_clinica WHERE id_consulta=5001 AND consecutivo_observacion=1 AND num_version=3 AND es_vigente)
  OR (SELECT count(*) FROM auditoria_resultados)<>8 THEN
  RAISE EXCEPTION 'Estado final de auditoria incorrecto';
 END IF;
END $$;
SELECT * FROM auditoria_resultados ORDER BY id;
SELECT id_cita,id_medico,revision FROM cita WHERE id_cita=9801;
SELECT num_version,es_vigente FROM observacion_clinica WHERE id_consulta=5001 AND consecutivo_observacion=1 ORDER BY num_version;
SET CONSTRAINTS ALL IMMEDIATE;
ROLLBACK;
