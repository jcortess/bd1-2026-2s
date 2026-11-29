\set ON_ERROR_STOP on
SET search_path=huellas,pg_catalog;
SET TIME ZONE 'America/Costa_Rica';
-- Auditoría de consolidación, solo lectura. Después de 14 y de las carreras P02.
SELECT version(),current_database(),current_user,current_setting('server_encoding') AS codificacion,
    current_setting('TimeZone') AS zona;
DO $$
DECLARE v_tabla text;
BEGIN
    FOREACH v_tabla IN ARRAY ARRAY['persona','medio_contacto','participacion','reporte','animal',
        'reporte_animal','organizacion_externa','ingreso','ubicacion','ubicacion_especie_aceptada',
        'estancia','evaluacion_salud','diagnostico','diagnostico_revision','indicacion',
        'indicacion_diagnostico','aplicacion_indicacion','cambio_disponibilidad','solicitud_adopcion',
        'solicitud_animal','evento_solicitud','reserva','adopcion','adopcion_responsable',
        'seguimiento_adopcion','restriccion_persona','resultado_etapa','compatibilidad_animal_hogar'] LOOP
        IF NOT EXISTS (SELECT FROM pg_class WHERE oid=to_regclass('huellas.'||v_tabla) AND relkind='r') THEN
            RAISE EXCEPTION 'AU01: falta tabla %',v_tabla;
        END IF;
        IF has_table_privilege('huellas_g05_operador','huellas.'||v_tabla,'INSERT,UPDATE,DELETE,TRUNCATE,TRIGGER') THEN
            RAISE EXCEPTION 'AU02: escritura directa operativa habilitada en %',v_tabla;
        END IF;
    END LOOP;
    IF (SELECT count(*) FROM pg_class WHERE relnamespace='huellas'::regnamespace AND relkind='r')<>28 THEN
        RAISE EXCEPTION 'AU01: inventario físico distinto de las 28 tablas';
    END IF;
    IF EXISTS (SELECT FROM pg_constraint WHERE connamespace='huellas'::regnamespace AND NOT convalidated) THEN
        RAISE EXCEPTION 'AU03: restricción sin validar';
    END IF;
    IF has_schema_privilege('huellas_g05_operador','huellas','CREATE')
       OR has_function_privilege('huellas_g05_operador',
            'huellas._exigir_compatibilidad(bigint,text,bigint,timestamptz)','EXECUTE') THEN
        RAISE EXCEPTION 'AU02: acceso a DDL o consumidor privado';
    END IF;
    IF EXISTS (SELECT FROM pg_proc p CROSS JOIN LATERAL
        aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a
        WHERE p.pronamespace='huellas'::regnamespace AND p.prosecdef
          AND a.grantee=0 AND a.privilege_type='EXECUTE') THEN
        RAISE EXCEPTION 'AU02: función SECURITY DEFINER expuesta a PUBLIC';
    END IF;
    IF EXISTS (SELECT FROM ingreso i WHERE NOT EXISTS (SELECT FROM evaluacion_salud e
        WHERE e.ingreso_id=i.id_ingreso AND e.tipo_evaluacion='INICIAL')) THEN
        RAISE EXCEPTION 'AU04: etapa sin evaluación inicial';
    END IF;
    IF EXISTS (SELECT FROM solicitud_adopcion s WHERE
        (SELECT count(*) FROM evento_solicitud e WHERE e.solicitud_id=s.id_solicitud AND e.tipo_evento='RECEPCION')<>1) THEN
        RAISE EXCEPTION 'AU04: recepción de solicitud ausente o duplicada';
    END IF;
    IF EXISTS (SELECT FROM ingreso i WHERE i.fecha_cierre IS NOT NULL
        AND NOT EXISTS (SELECT FROM adopcion a WHERE a.ingreso_id=i.id_ingreso)
        AND NOT EXISTS (SELECT FROM resultado_etapa r WHERE r.ingreso_id=i.id_ingreso)) THEN
        RAISE EXCEPTION 'AU05: etapa cerrada sin resultado identificado';
    END IF;
    IF EXISTS (SELECT FROM v_control_adopciones_jeank WHERE estado_integridad<>'CONSISTENTE') THEN
        RAISE EXCEPTION 'AU05: formalización inconsistente';
    END IF;
END $$;
SELECT c.relname AS relacion,count(a.attnum) AS atributos,
    has_table_privilege('huellas_g05_operador',c.oid,'SELECT') AS select_tabla,
    has_table_privilege('huellas_g05_operador',c.oid,'INSERT,UPDATE,DELETE,TRUNCATE,TRIGGER') AS escritura_directa
FROM pg_class c JOIN pg_attribute a ON a.attrelid=c.oid AND a.attnum>0 AND NOT a.attisdropped
WHERE c.relnamespace='huellas'::regnamespace AND c.relkind='r'
GROUP BY c.oid,c.relname ORDER BY c.relname;
SELECT (SELECT count(*) FROM pg_class WHERE relnamespace='huellas'::regnamespace AND relkind='r') AS tablas,
    (SELECT count(*) FROM pg_attribute a JOIN pg_class c ON c.oid=a.attrelid
        WHERE c.relnamespace='huellas'::regnamespace AND c.relkind='r' AND a.attnum>0 AND NOT a.attisdropped) AS atributos,
    (SELECT count(*) FROM pg_constraint WHERE connamespace='huellas'::regnamespace AND contype='f') AS claves_foraneas;
SELECT * FROM v_control_adopciones_jeank ORDER BY id_adopcion;
SELECT id_ingreso,animal_codigo,fecha_cierre,resultado FROM v_resultados_etapa_jeank ORDER BY id_ingreso;
SELECT conrelid::regclass AS relacion,conname,pg_get_constraintdef(oid) AS definicion
FROM pg_constraint WHERE connamespace='huellas'::regnamespace AND contype IN ('p','u','f','x')
ORDER BY conrelid::regclass::text,conname;
