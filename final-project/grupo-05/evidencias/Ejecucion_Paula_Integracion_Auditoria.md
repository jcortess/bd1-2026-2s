# Auditoría del modelo completo · Paula, 28-11-2026

Base `huellas_g05_paula_integracion_20261128_a`, luego de integración y concurrencia. Los SELECT de tablas con permiso false no implican falta de consulta: los objetos de Jeank también se ofrecen por vistas autorizadas.


## pruebas/16_auditoria_modelo_paula.sql

Salida 0.

```text
SET
SET
                                                             version                                                             |             current_database             | current_user | codificacion |        zona        
---------------------------------------------------------------------------------------------------------------------------------+------------------------------------------+--------------+--------------+--------------------
 PostgreSQL 18.6 (Ubuntu 18.6-0ubuntu0.26.04.1) on x86_64-pc-linux-gnu, compiled by gcc (Ubuntu 15.2.0-16ubuntu1) 15.2.0, 64-bit | huellas_g05_paula_integracion_20261128_a | postgres     | UTF8         | America/Costa_Rica
(1 row)

DO
          relacion           | atributos | select_tabla | escritura_directa 
-----------------------------+-----------+--------------+-------------------
 adopcion                    |        12 | t            | f
 adopcion_responsable        |         2 | t            | f
 animal                      |         9 | t            | f
 aplicacion_indicacion       |         6 | t            | f
 cambio_disponibilidad       |         9 | t            | f
 compatibilidad_animal_hogar |        13 | t            | f
 diagnostico                 |         2 | t            | f
 diagnostico_revision        |         4 | t            | f
 estancia                    |        14 | t            | f
 evaluacion_salud            |        11 | t            | f
 evento_solicitud            |        12 | t            | f
 indicacion                  |         7 | t            | f
 indicacion_diagnostico      |         3 | t            | f
 ingreso                     |        12 | t            | f
 medio_contacto              |         4 | t            | f
 organizacion_externa        |         2 | t            | f
 participacion               |         8 | t            | f
 persona                     |         2 | t            | f
 reporte                     |         5 | t            | f
 reporte_animal              |         2 | t            | f
 reserva                     |         9 | t            | f
 restriccion_persona         |         6 | t            | f
 resultado_etapa             |         8 | t            | f
 seguimiento_adopcion        |        10 | t            | f
 solicitud_adopcion          |         8 | t            | f
 solicitud_animal            |         3 | t            | f
 ubicacion                   |         9 | t            | f
 ubicacion_especie_aceptada  |         2 | t            | f
(28 rows)

 tablas | atributos | claves_foraneas 
--------+-----------+-----------------
     28 |       194 |              62
(1 row)

 id_adopcion | animal_codigo | ingreso_id |     fecha_entrega      |      fecha_cierre      |   fecha_fin_reserva    | estado_integridad 
-------------+---------------+------------+------------------------+------------------------+------------------------+-------------------
           2 | HS-01         |          1 | 2026-10-15 12:00:00-06 | 2026-10-15 12:00:00-06 | 2026-10-15 12:00:00-06 | CONSISTENTE
(1 row)

 id_ingreso | animal_codigo |      fecha_cierre      |     resultado      
------------+---------------+------------------------+--------------------
          1 | HS-01         | 2026-10-15 12:00:00-06 | ADOPCION
          2 | HS-02         |                        | ETAPA_ABIERTA
          3 | HS-03         |                        | ETAPA_ABIERTA
          4 | HS-04         |                        | ETAPA_ABIERTA
          5 | HS-05         |                        | ETAPA_ABIERTA
          6 | HS-06         |                        | ETAPA_ABIERTA
          7 | HS-07         |                        | ETAPA_ABIERTA
          8 | HS-08         |                        | ETAPA_ABIERTA
          9 | HS-09         |                        | ETAPA_ABIERTA
         10 | HS-10         |                        | ETAPA_ABIERTA
         11 | HS-11         |                        | ETAPA_ABIERTA
         12 | HS-12         |                        | ETAPA_ABIERTA
         13 | HS-13         |                        | ETAPA_ABIERTA
         14 | HS-14         |                        | ETAPA_ABIERTA
         15 | HS-15         |                        | ETAPA_ABIERTA
         16 | HS-16         |                        | ETAPA_ABIERTA
         17 | HS-17         |                        | ETAPA_ABIERTA
         19 | PA-ETAPAS     | 2026-10-05 00:00:00-06 | CUIDADO_PROLONGADO
         20 | PA-ETAPAS     |                        | ETAPA_ABIERTA
(19 rows)

          relacion           |                            conname                            |                                                                                                               definicion                                                                                                                
-----------------------------+---------------------------------------------------------------+-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
 adopcion                    | adopcion_animal_uq                                            | UNIQUE (id_adopcion, animal_codigo)
 adopcion                    | adopcion_clave_operacion_key                                  | UNIQUE (clave_operacion)
 adopcion                    | adopcion_compatibilidad_fk                                    | FOREIGN KEY (compatibilidad_id, solicitud_id, animal_codigo, ingreso_id) REFERENCES compatibilidad_animal_hogar(id_compatibilidad, solicitud_id, animal_codigo, ingreso_id)
 adopcion                    | adopcion_ingreso_animal_fk                                    | FOREIGN KEY (ingreso_id, animal_codigo) REFERENCES ingreso(id_ingreso, animal_codigo)
 adopcion                    | adopcion_ingreso_id_key                                       | UNIQUE (ingreso_id)
 adopcion                    | adopcion_pkey                                                 | PRIMARY KEY (id_adopcion)
 adopcion                    | adopcion_reserva_contexto_fk                                  | FOREIGN KEY (reserva_id, solicitud_id, animal_codigo, ingreso_id) REFERENCES reserva(id_reserva, solicitud_id, animal_codigo, ingreso_id)
 adopcion                    | adopcion_reserva_id_key                                       | UNIQUE (reserva_id)
 adopcion                    | adopcion_responsable_entrega_id_fkey                          | FOREIGN KEY (responsable_entrega_id) REFERENCES persona(id_persona)
 adopcion                    | adopcion_solicitud_animal_fk                                  | FOREIGN KEY (solicitud_id, animal_codigo) REFERENCES solicitud_animal(solicitud_id, animal_codigo)
 adopcion_responsable        | adopcion_responsable_adopcion_id_fkey                         | FOREIGN KEY (adopcion_id) REFERENCES adopcion(id_adopcion)
 adopcion_responsable        | adopcion_responsable_persona_id_fkey                          | FOREIGN KEY (persona_id) REFERENCES persona(id_persona)
 adopcion_responsable        | adopcion_responsable_pkey                                     | PRIMARY KEY (adopcion_id, persona_id)
 animal                      | animal_numero_microchip_key                                   | UNIQUE (numero_microchip)
 animal                      | animal_pkey                                                   | PRIMARY KEY (codigo_interno)
 aplicacion_indicacion       | aplicacion_indicacion_indicacion_id_fkey                      | FOREIGN KEY (indicacion_id) REFERENCES indicacion(id_indicacion)
 aplicacion_indicacion       | aplicacion_indicacion_pkey                                    | PRIMARY KEY (id_aplicacion)
 aplicacion_indicacion       | aplicacion_indicacion_responsable_id_fkey                     | FOREIGN KEY (responsable_id) REFERENCES persona(id_persona)
 cambio_disponibilidad       | cambio_disponibilidad_participacion_responsable_id_fkey       | FOREIGN KEY (participacion_responsable_id) REFERENCES participacion(id_participacion)
 cambio_disponibilidad       | cambio_disponibilidad_pkey                                    | PRIMARY KEY (id_cambio)
 cambio_disponibilidad       | cambio_disponibilidad_responsable_id_fkey                     | FOREIGN KEY (responsable_id) REFERENCES persona(id_persona)
 cambio_disponibilidad       | disponibilidad_ingreso_animal_fk                              | FOREIGN KEY (ingreso_id, animal_codigo) REFERENCES ingreso(id_ingreso, animal_codigo)
 compatibilidad_animal_hogar | compatibilidad_actividad_fk                                   | FOREIGN KEY (actividad_contexto_id, solicitud_id) REFERENCES evento_solicitud(id_evento_solicitud, solicitud_id)
 compatibilidad_animal_hogar | compatibilidad_animal_hogar_clave_operacion_key               | UNIQUE (clave_operacion)
 compatibilidad_animal_hogar | compatibilidad_animal_hogar_participacion_responsable_id_fkey | FOREIGN KEY (participacion_responsable_id) REFERENCES participacion(id_participacion)
 compatibilidad_animal_hogar | compatibilidad_animal_hogar_pkey                              | PRIMARY KEY (id_compatibilidad)
 compatibilidad_animal_hogar | compatibilidad_animal_hogar_responsable_id_fkey               | FOREIGN KEY (responsable_id) REFERENCES persona(id_persona)
 compatibilidad_animal_hogar | compatibilidad_contexto_uq                                    | UNIQUE (id_compatibilidad, solicitud_id, animal_codigo, ingreso_id)
 compatibilidad_animal_hogar | compatibilidad_ingreso_fk                                     | FOREIGN KEY (ingreso_id, animal_codigo) REFERENCES ingreso(id_ingreso, animal_codigo)
 compatibilidad_animal_hogar | compatibilidad_interes_fk                                     | FOREIGN KEY (solicitud_id, animal_codigo) REFERENCES solicitud_animal(solicitud_id, animal_codigo)
 diagnostico                 | diagnostico_nombre_estandarizado_key                          | UNIQUE (nombre_estandarizado)
 diagnostico                 | diagnostico_pkey                                              | PRIMARY KEY (id_diagnostico)
 diagnostico_revision        | diagnostico_revision_diagnostico_id_fkey                      | FOREIGN KEY (diagnostico_id) REFERENCES diagnostico(id_diagnostico)
 diagnostico_revision        | diagnostico_revision_pkey                                     | PRIMARY KEY (evaluacion_id, diagnostico_id)
 diagnostico_revision        | fk_diagnostico_revision_evaluacion                            | FOREIGN KEY (evaluacion_id, tipo_evaluacion) REFERENCES evaluacion_salud(id_evaluacion, tipo_evaluacion)
 estancia                    | estancia_actor_entrada_id_fkey                                | FOREIGN KEY (actor_entrada_id) REFERENCES persona(id_persona)
 estancia                    | estancia_actor_salida_id_fkey                                 | FOREIGN KEY (actor_salida_id) REFERENCES persona(id_persona)
 estancia                    | estancia_aprobacion_hogar_id_fkey                             | FOREIGN KEY (aprobacion_hogar_id) REFERENCES participacion(id_participacion)
 estancia                    | estancia_ingreso_animal_fk                                    | FOREIGN KEY (ingreso_id, animal_codigo) REFERENCES ingreso(id_ingreso, animal_codigo)
 estancia                    | estancia_no_solapa                                            | EXCLUDE USING gist (((animal_codigo)::text) WITH =, tstzrange((fecha_inicio_real)::timestamp with time zone, (fecha_fin_real)::timestamp with time zone, '[)'::text) WITH &&)
 estancia                    | estancia_pkey                                                 | PRIMARY KEY (id_estancia)
 estancia                    | estancia_ubicacion_id_fkey                                    | FOREIGN KEY (ubicacion_id) REFERENCES ubicacion(id_ubicacion)
 evaluacion_salud            | evaluacion_ingreso_animal_fk                                  | FOREIGN KEY (ingreso_id, animal_codigo) REFERENCES ingreso(id_ingreso, animal_codigo)
 evaluacion_salud            | evaluacion_salud_pkey                                         | PRIMARY KEY (id_evaluacion)
 evaluacion_salud            | evaluacion_salud_registro_veterinario_id_fkey                 | FOREIGN KEY (registro_veterinario_id) REFERENCES participacion(id_participacion)
 evaluacion_salud            | evaluacion_salud_veterinario_id_fkey                          | FOREIGN KEY (veterinario_id) REFERENCES persona(id_persona)
 evaluacion_salud            | uq_evaluacion_id_tipo                                         | UNIQUE (id_evaluacion, tipo_evaluacion)
 evento_solicitud            | evento_antecedente_fk                                         | FOREIGN KEY (antecedente_decision_id, solicitud_id) REFERENCES evento_solicitud(id_evento_solicitud, solicitud_id)
 evento_solicitud            | evento_contexto_uq                                            | UNIQUE (id_evento_solicitud, solicitud_id)
 evento_solicitud            | evento_solicitud_clave_operacion_key                          | UNIQUE (clave_operacion)
 evento_solicitud            | evento_solicitud_participacion_responsable_id_fkey            | FOREIGN KEY (participacion_responsable_id) REFERENCES participacion(id_participacion)
 evento_solicitud            | evento_solicitud_pkey                                         | PRIMARY KEY (id_evento_solicitud)
 evento_solicitud            | evento_solicitud_responsable_id_fkey                          | FOREIGN KEY (responsable_id) REFERENCES persona(id_persona)
 evento_solicitud            | evento_solicitud_solicitud_id_fkey                            | FOREIGN KEY (solicitud_id) REFERENCES solicitud_adopcion(id_solicitud)
 indicacion                  | indicacion_contexto_uq                                        | UNIQUE (id_indicacion, evaluacion_id)
 indicacion                  | indicacion_indicacion_sustituida_id_fkey                      | FOREIGN KEY (indicacion_sustituida_id) REFERENCES indicacion(id_indicacion)
 indicacion                  | indicacion_pkey                                               | PRIMARY KEY (id_indicacion)
 indicacion                  | indicacion_revision_fk                                        | FOREIGN KEY (evaluacion_id, tipo_evaluacion) REFERENCES evaluacion_salud(id_evaluacion, tipo_evaluacion)
 indicacion_diagnostico      | indicacion_diagnostico_contexto_fk                            | FOREIGN KEY (indicacion_id, evaluacion_id) REFERENCES indicacion(id_indicacion, evaluacion_id)
 indicacion_diagnostico      | indicacion_diagnostico_pkey                                   | PRIMARY KEY (indicacion_id, diagnostico_id)
 indicacion_diagnostico      | indicacion_diagnostico_revision_fk                            | FOREIGN KEY (evaluacion_id, diagnostico_id) REFERENCES diagnostico_revision(evaluacion_id, diagnostico_id)
 ingreso                     | ingreso_adopcion_origen_fk                                    | FOREIGN KEY (adopcion_origen_id, animal_codigo) REFERENCES adopcion(id_adopcion, animal_codigo)
 ingreso                     | ingreso_adopcion_origen_id_key                                | UNIQUE (adopcion_origen_id)
 ingreso                     | ingreso_animal_codigo_fkey                                    | FOREIGN KEY (animal_codigo) REFERENCES animal(codigo_interno)
 ingreso                     | ingreso_animal_uq                                             | UNIQUE (id_ingreso, animal_codigo)
 ingreso                     | ingreso_etapas_no_solapan                                     | EXCLUDE USING gist (((animal_codigo)::text) WITH =, tstzrange((fecha_ingreso)::timestamp with time zone, (fecha_cierre)::timestamp with time zone, '[)'::text) WITH &&)
 ingreso                     | ingreso_organizacion_origen_id_fkey                           | FOREIGN KEY (organizacion_origen_id) REFERENCES organizacion_externa(id_organizacion)
 ingreso                     | ingreso_pkey                                                  | PRIMARY KEY (id_ingreso)
 ingreso                     | ingreso_propietario_anterior_id_fkey                          | FOREIGN KEY (propietario_anterior_id) REFERENCES persona(id_persona)
 ingreso                     | ingreso_receptor_devolucion_id_fkey                           | FOREIGN KEY (receptor_devolucion_id) REFERENCES persona(id_persona)
 medio_contacto              | medio_contacto_persona_id_fkey                                | FOREIGN KEY (persona_id) REFERENCES persona(id_persona)
 medio_contacto              | medio_contacto_pkey                                           | PRIMARY KEY (id_medio)
 organizacion_externa        | organizacion_externa_pkey                                     | PRIMARY KEY (id_organizacion)
 participacion               | participacion_persona_id_fkey                                 | FOREIGN KEY (persona_id) REFERENCES persona(id_persona)
 participacion               | participacion_pkey                                            | PRIMARY KEY (id_participacion)
 persona                     | persona_pkey                                                  | PRIMARY KEY (id_persona)
 reporte                     | reporte_pkey                                                  | PRIMARY KEY (id_reporte)
 reporte                     | reporte_reportante_id_fkey                                    | FOREIGN KEY (reportante_id) REFERENCES persona(id_persona)
 reporte_animal              | reporte_animal_animal_codigo_fkey                             | FOREIGN KEY (animal_codigo) REFERENCES animal(codigo_interno)
 reporte_animal              | reporte_animal_pkey                                           | PRIMARY KEY (reporte_id, animal_codigo)
 reporte_animal              | reporte_animal_reporte_id_fkey                                | FOREIGN KEY (reporte_id) REFERENCES reporte(id_reporte)
 reserva                     | reserva_clave_operacion_key                                   | UNIQUE (clave_operacion)
 reserva                     | reserva_compatibilidad_fk                                     | FOREIGN KEY (compatibilidad_id, solicitud_id, animal_codigo, ingreso_id) REFERENCES compatibilidad_animal_hogar(id_compatibilidad, solicitud_id, animal_codigo, ingreso_id)
 reserva                     | reserva_contexto_uq                                           | UNIQUE (id_reserva, solicitud_id, animal_codigo, ingreso_id)
 reserva                     | reserva_ingreso_animal_fk                                     | FOREIGN KEY (ingreso_id, animal_codigo) REFERENCES ingreso(id_ingreso, animal_codigo)
 reserva                     | reserva_pkey                                                  | PRIMARY KEY (id_reserva)
 reserva                     | reserva_responsable_id_fkey                                   | FOREIGN KEY (responsable_id) REFERENCES persona(id_persona)
 reserva                     | reserva_solicitud_animal_fk                                   | FOREIGN KEY (solicitud_id, animal_codigo) REFERENCES solicitud_animal(solicitud_id, animal_codigo)
 restriccion_persona         | restriccion_persona_persona_afectada_id_fkey                  | FOREIGN KEY (persona_afectada_id) REFERENCES persona(id_persona)
 restriccion_persona         | restriccion_persona_pkey                                      | PRIMARY KEY (id_restriccion)
 restriccion_persona         | restriccion_persona_responsable_decision_id_fkey              | FOREIGN KEY (responsable_decision_id) REFERENCES persona(id_persona)
 resultado_etapa             | resultado_etapa_ingreso_id_fkey                               | FOREIGN KEY (ingreso_id) REFERENCES ingreso(id_ingreso)
 resultado_etapa             | resultado_etapa_ingreso_id_key                                | UNIQUE (ingreso_id)
 resultado_etapa             | resultado_etapa_organizacion_destino_id_fkey                  | FOREIGN KEY (organizacion_destino_id) REFERENCES organizacion_externa(id_organizacion)
 resultado_etapa             | resultado_etapa_pkey                                          | PRIMARY KEY (id_resultado)
 resultado_etapa             | resultado_etapa_responsable_id_fkey                           | FOREIGN KEY (responsable_id) REFERENCES persona(id_persona)
 seguimiento_adopcion        | seguimiento_adopcion_adopcion_id_fkey                         | FOREIGN KEY (adopcion_id) REFERENCES adopcion(id_adopcion)
 seguimiento_adopcion        | seguimiento_adopcion_pkey                                     | PRIMARY KEY (id_seguimiento)
 seguimiento_adopcion        | seguimiento_adopcion_responsable_id_fkey                      | FOREIGN KEY (responsable_id) REFERENCES persona(id_persona)
 seguimiento_adopcion        | seguimiento_contexto_uq                                       | UNIQUE (id_seguimiento, adopcion_id)
 seguimiento_adopcion        | seguimiento_origen_fk                                         | FOREIGN KEY (seguimiento_origen_id, adopcion_id) REFERENCES seguimiento_adopcion(id_seguimiento, adopcion_id)
 solicitud_adopcion          | solicitud_adopcion_clave_operacion_key                        | UNIQUE (clave_operacion)
 solicitud_adopcion          | solicitud_adopcion_pkey                                       | PRIMARY KEY (id_solicitud)
 solicitud_adopcion          | solicitud_adopcion_solicitante_id_fkey                        | FOREIGN KEY (solicitante_id) REFERENCES persona(id_persona)
 solicitud_animal            | solicitud_animal_animal_codigo_fkey                           | FOREIGN KEY (animal_codigo) REFERENCES animal(codigo_interno)
 solicitud_animal            | solicitud_animal_pkey                                         | PRIMARY KEY (solicitud_id, animal_codigo)
 solicitud_animal            | solicitud_animal_solicitud_id_fkey                            | FOREIGN KEY (solicitud_id) REFERENCES solicitud_adopcion(id_solicitud)
 ubicacion                   | ubicacion_ofertas_no_solapan                                  | EXCLUDE USING gist (((codigo_hogar)::text) WITH =, tstzrange((disponibilidad_desde)::timestamp with time zone, (disponibilidad_hasta)::timestamp with time zone, '[)'::text) WITH &&) WHERE ((tipo_ubicacion = 'HOGAR_TEMPORAL'::text))
 ubicacion                   | ubicacion_persona_oferente_id_fkey                            | FOREIGN KEY (persona_oferente_id) REFERENCES persona(id_persona)
 ubicacion                   | ubicacion_pkey                                                | PRIMARY KEY (id_ubicacion)
 ubicacion_especie_aceptada  | ubicacion_especie_aceptada_pkey                               | PRIMARY KEY (ubicacion_id, especie)
 ubicacion_especie_aceptada  | ubicacion_especie_aceptada_ubicacion_id_fkey                  | FOREIGN KEY (ubicacion_id) REFERENCES ubicacion(id_ubicacion)
(112 rows)


```


## pruebas/04_consultas_paula.sql

Salida 0.

```text
SET
                                                             version                                                             |             current_database             | current_user 
---------------------------------------------------------------------------------------------------------------------------------+------------------------------------------+--------------
 PostgreSQL 18.6 (Ubuntu 18.6-0ubuntu0.26.04.1) on x86_64-pc-linux-gnu, compiled by gcc (Ubuntu 15.2.0-16ubuntu1) 15.2.0, 64-bit | huellas_g05_paula_integracion_20261128_a | postgres
(1 row)

 id_reporte | reportante_id |     fecha_reporte      | lugar_aproximado |      situacion_observada      | animal_codigo 
------------+---------------+------------------------+------------------+-------------------------------+---------------
          1 |           103 | 2026-10-04 07:00:00-06 | Parque ficticio  | Dos perros encontrados juntos | HS-01
          1 |           103 | 2026-10-04 07:00:00-06 | Parque ficticio  | Dos perros encontrados juntos | HS-02
          2 |               |                        |                  |                               | 
(3 rows)

 id_diagnostico | nombre_estandarizado 
----------------+----------------------
              1 | Dermatitis
              2 | Otitis
(2 rows)

 evaluacion_id |   tipo_evaluacion    | diagnostico_id | estado_diagnostico 
---------------+----------------------+----------------+--------------------
          1001 | REVISION_VETERINARIA |              1 | CONFIRMADO
          1001 | REVISION_VETERINARIA |              2 | PROVISIONAL
          1002 | REVISION_VETERINARIA |              1 | CONFIRMADO
          1002 | REVISION_VETERINARIA |              2 | DESCARTADO
(4 rows)

 id_solicitud | solicitante_id |        estado         | decision_id | responsable_id |                               razon                               | es_general 
--------------+----------------+-----------------------+-------------+----------------+-------------------------------------------------------------------+------------
            1 |            101 | APROBADA              |           3 |              1 | Condiciones generales adecuadas; valorar cada animal              | f
            2 |            102 | RECIBIDA              |           4 |              1 | Recepción de solicitud                                            | f
            3 |            101 | RECHAZADA             |           8 |              1 | La información disponible no acredita condiciones para el cuidado | t
            4 |            101 | RECIBIDA              |           9 |              1 | Recepción de solicitud                                            | t
            5 |            102 | VENCIDA               |          16 |              1 | Rectificación administrativa documentada sin plazo automático     | t
           13 |            101 | APROBADA              |          31 |              1 | Condiciones generales valoradas; falta compatibilidad individual  | f
           14 |            101 | PENDIENTE_INFORMACION |          39 |              7 | Revisión informada posterior al conflicto                         | t
           15 |            102 | RECHAZADA             |          37 |              7 | Decisión B confirmada después del ROLLBACK de A                   | t
(8 rows)

 id_solicitud | solicitante_id |        estado         
--------------+----------------+-----------------------
            3 |            101 | RECHAZADA
            4 |            101 | RECIBIDA
            5 |            102 | VENCIDA
           14 |            101 | PENDIENTE_INFORMACION
           15 |            102 | RECHAZADA
(5 rows)

 solicitud_id | animal_codigo |     fecha_interes      
--------------+---------------+------------------------
            1 | HS-01         | 2026-10-07 09:00:00-06
            1 | HS-02         | 2026-10-07 09:00:00-06
            2 | HS-01         | 2026-10-07 08:00:00-06
            2 | HS-02         | 2026-10-07 08:00:00-06
           13 | HS-01         | 2026-10-14 09:30:00-06
           13 | HS-02         | 2026-10-14 09:30:00-06
(6 rows)

 solicitud_id |         fecha          | id_evento_solicitud | antecedente_decision_id | tipo_evento  | responsable_id |         resultado_actividad         |   estado_resultante   |                                observaciones                                |                               razon                               
--------------+------------------------+---------------------+-------------------------+--------------+----------------+-------------------------------------+-----------------------+-----------------------------------------------------------------------------+-------------------------------------------------------------------
            1 | 2026-10-07 08:00:00-06 |                   1 |                         | RECEPCION    |              1 |                                     | RECIBIDA              |                                                                             | Recepción de solicitud
            1 | 2026-10-07 10:00:00-06 |                   2 |                         | ENTREVISTA   |              7 | Favorable en entrevista             |                       | Se revisaron condiciones y cuidados; visita no necesaria en este caso       | 
            1 | 2026-10-07 11:00:00-06 |                   3 |                       1 | DECISION     |              1 |                                     | APROBADA              |                                                                             | Condiciones generales adecuadas; valorar cada animal
            2 | 2026-10-07 08:00:00-06 |                   4 |                         | RECEPCION    |              1 |                                     | RECIBIDA              |                                                                             | Recepción de solicitud
            3 | 2026-10-08 08:00:00-06 |                   5 |                         | RECEPCION    |              1 |                                     | RECIBIDA              |                                                                             | Recepción de solicitud
            3 | 2026-10-08 09:00:00-06 |                   6 |                       5 | DECISION     |              1 |                                     | PENDIENTE_INFORMACION |                                                                             | Falta precisar el espacio disponible
            3 | 2026-10-08 10:00:00-06 |                   7 |                         | INFORMACION  |              7 | No se completó lo solicitado        |                       | Se conserva la comunicación y su resultado                                  | 
            3 | 2026-10-08 11:00:00-06 |                   8 |                       6 | DECISION     |              1 |                                     | RECHAZADA             |                                                                             | La información disponible no acredita condiciones para el cuidado
            4 | 2026-10-09 08:00:00-06 |                   9 |                         | RECEPCION    |              1 |                                     | RECIBIDA              |                                                                             | Recepción de solicitud
            5 | 2026-10-09 00:00:00-06 |                  10 |                         | RECEPCION    |              1 |                                     | RECIBIDA              |                                                                             | Recepción de solicitud
            5 | 2026-10-09 01:00:00-06 |                  11 |                      10 | DECISION     |              1 |                                     | EN_EVALUACION         |                                                                             | Inicio de evaluación
            5 | 2026-10-09 02:00:00-06 |                  12 |                      11 | DECISION     |              1 |                                     | PENDIENTE_INFORMACION |                                                                             | Información requerida
            5 | 2026-10-09 03:00:00-06 |                  13 |                         | VISITA_HOGAR |              7 | Se observan condiciones suficientes |                       | Visita pertinente en este caso concreto                                     | 
            5 | 2026-10-09 04:00:00-06 |                  14 |                      12 | DECISION     |              1 |                                     | APROBADA              |                                                                             | Decisión fundada
            5 | 2026-10-09 05:00:00-06 |                  15 |                      14 | DECISION     |              1 |                                     | CANCELADA             |                                                                             | Desistimiento comunicado
            5 | 2026-10-09 06:00:00-06 |                  16 |                      15 | DECISION     |              1 |                                     | VENCIDA               |                                                                             | Rectificación administrativa documentada sin plazo automático
           13 | 2026-10-14 09:00:00-06 |                  29 |                         | RECEPCION    |              1 |                                     | RECIBIDA              |                                                                             | Recepción de solicitud
           13 | 2026-10-14 10:00:00-06 |                  30 |                         | ENTREVISTA   |              7 | Condiciones generales adecuadas     |                       | Se documentaron vivienda, integrantes, experiencia y condiciones de cuidado | 
           13 | 2026-10-14 10:30:00-06 |                  31 |                      29 | DECISION     |              1 |                                     | APROBADA              |                                                                             | Condiciones generales valoradas; falta compatibilidad individual
           14 | 2026-10-12 08:00:00-06 |                  32 |                         | RECEPCION    |              1 |                                     | RECIBIDA              |                                                                             | Recepción de solicitud
           14 | 2026-10-12 09:00:00-06 |                  34 |                      32 | DECISION     |              1 |                                     | APROBADA              |                                                                             | Decisión concurrente A
           14 | 2026-10-12 11:00:00-06 |                  39 |                      34 | DECISION     |              7 |                                     | PENDIENTE_INFORMACION |                                                                             | Revisión informada posterior al conflicto
           15 | 2026-10-12 08:00:00-06 |                  33 |                         | RECEPCION    |              1 |                                     | RECIBIDA              |                                                                             | Recepción de solicitud
           15 | 2026-10-12 10:00:00-06 |                  37 |                      33 | DECISION     |              7 |                                     | RECHAZADA             |                                                                             | Decisión B confirmada después del ROLLBACK de A
(24 rows)

 solicitud_id | animal_codigo | ingreso_id |         fecha          | responsable_id |       resultado       |                              valoracion_hogar                              |                    razon                    |                    observaciones                     | solicitante_id |      informacion_vivienda       |        integrantes_hogar        |  experiencia_animales  |            condiciones_cuidado             | actividad_contexto_id | tipo_actividad 
--------------+---------------+------------+------------------------+----------------+-----------------------+----------------------------------------------------------------------------+---------------------------------------------+------------------------------------------------------+----------------+---------------------------------+---------------------------------+------------------------+--------------------------------------------+-----------------------+----------------
            1 | HS-01         |          1 | 2026-10-07 12:00:00-06 |              1 | FAVORABLE             | Patio cerrado y tiempo compatibles con las necesidades de Luna             | Correspondencia favorable para este animal  | Evaluación individual, no adjudicación               |            101 | Casa A con patio cerrado        | Dos adultos                     | Sin experiencia previa | Tiempo diario y atención veterinaria       |                     2 | ENTREVISTA
            1 | HS-01         |          1 | 2026-10-10 00:00:00-06 |              1 | PENDIENTE_INFORMACION | Nueva valoración del mismo hogar                                           | Se requiere aclarar el cuidado              | Mantener valoración anterior como historia           |            101 | Casa A con patio cerrado        | Dos adultos                     | Sin experiencia previa | Tiempo diario y atención veterinaria       |                       | 
            1 | HS-02         |          2 | 2026-10-07 12:00:00-06 |              1 | NO_FAVORABLE          | El tiempo de acompañamiento ofrecido resulta insuficiente para Milo        | Necesidades de este animal diferentes       | Se conserva el interés; sin reserva                  |            101 | Casa A con patio cerrado        | Dos adultos                     | Sin experiencia previa | Tiempo diario y atención veterinaria       |                     2 | ENTREVISTA
           13 | HS-01         |          1 | 2026-10-14 11:00:00-06 |              1 | FAVORABLE             | Patio y cuidados compatibles con las necesidades de Luna                   | Valoración favorable de este animal y hogar | Sin adjudicación implícita                           |            101 | Casa integrada con patio seguro | Dos adultos del hogar integrado | Experiencia declarada  | Cuidados diarios y seguimiento profesional |                    30 | ENTREVISTA
           13 | HS-02         |          2 | 2026-10-14 11:00:00-06 |              1 | NO_FAVORABLE          | Las necesidades particulares de Milo requieren otra organización del hogar | Valoración individual no favorable          | No modifica aprobación general ni la otra valoración |            101 | Casa integrada con patio seguro | Dos adultos del hogar integrado | Experiencia declarada  | Cuidados diarios y seguimiento profesional |                    30 | ENTREVISTA
(5 rows)

 solicitud_id | animal_codigo | ingreso_id | id_compatibilidad |       resultado       
--------------+---------------+------------+-------------------+-----------------------
            1 | HS-01         |          1 |                10 | PENDIENTE_INFORMACION
            1 | HS-02         |          2 |                 2 | NO_FAVORABLE
           13 | HS-01         |          1 |                12 | FAVORABLE
           13 | HS-02         |          2 |                13 | NO_FAVORABLE
(4 rows)

 rechazada | posterior | solicitante_id |                           razon_rechazo                           
-----------+-----------+----------------+-------------------------------------------------------------------
         3 |         4 |            101 | La información disponible no acredita condiciones para el cuidado
         3 |        13 |            101 | La información disponible no acredita condiciones para el cuidado
         3 |        14 |            101 | La información disponible no acredita condiciones para el cuidado
(3 rows)

 id_evaluacion | animal_codigo | ingreso_id |    fecha_evaluacion    |   tipo_evaluacion    | veterinario_id | registro_veterinario_id |         motivo         |              observaciones               |  peso  |           recomendaciones           |                 diagnosticos                  
---------------+---------------+------------+------------------------+----------------------+----------------+-------------------------+------------------------+------------------------------------------+--------+-------------------------------------+-----------------------------------------------
             1 | HS-01         |          1 | 2026-10-04 08:00:00-06 | INICIAL              |                |                         |                        | Evaluación inicial ficticia al ingreso   |        |                                     | Sin diagnóstico
          1001 | HS-01         |          1 | 2026-10-05 09:00:00-06 | REVISION_VETERINARIA |              7 |                       8 | Control de piel y oído | Lesión leve y oído sensible              | 12.400 | Control profesional según evolución | Dermatitis (CONFIRMADO), Otitis (PROVISIONAL)
          1002 | HS-01         |          1 | 2026-10-06 09:00:00-06 | REVISION_VETERINARIA |              7 |                       8 | Revisión de evolución  | Piel en recuperación; oído sin hallazgos | 12.450 | Mantener seguimiento                | Dermatitis (CONFIRMADO), Otitis (DESCARTADO)
(3 rows)

 codigo_interno | revisiones | registros_confirmados 
----------------+------------+-----------------------
 HS-01          |          2 |                     2
 HS-02          |          0 |                     0
 HS-03          |          0 |                     0
 HS-04          |          0 |                     0
 HS-05          |          0 |                     0
 HS-06          |          0 |                     0
 HS-07          |          0 |                     0
 HS-08          |          0 |                     0
 HS-09          |          0 |                     0
 HS-10          |          0 |                     0
 HS-11          |          0 |                     0
 HS-12          |          0 |                     0
 HS-13          |          0 |                     0
 HS-14          |          0 |                     0
 HS-15          |          0 |                     0
 HS-16          |          0 |                     0
 HS-17          |          0 |                     0
 PA-ETAPAS      |          0 |                     0
(18 rows)

 id_cambio | animal_codigo | ingreso_id |         fecha          | estado_disponibilidad | responsable_id | participacion_responsable_id |        observacion_general         |                            valoracion_sanitaria                             
-----------+---------------+------------+------------------------+-----------------------+----------------+------------------------------+------------------------------------+-----------------------------------------------------------------------------
         1 | HS-01         |          1 | 2026-10-05 10:00:00-06 | HABILITADO            |              1 |                            1 | Decisión del equipo registrada     | Se considera compatible el cuidado domiciliario con el seguimiento indicado
         2 | HS-02         |          2 | 2026-10-05 10:00:00-06 | HABILITADO            |              1 |                            1 | Habilitación atribuible de ejemplo | Condición valorada por el equipo; sin automatismo por diagnóstico
(2 rows)

 relacion_reserva 
------------------
 huellas.reserva
(1 row)


```

## Contraste documental con pg_catalog

Se contrastaron las 28 secciones del diccionario y los 28 bloques Mermaid con los 194 atributos del motor: nombres, orden, tipos y nulabilidad física coinciden. Las 62 FK están identificadas en el diccionario y en el diagrama. Se normalizaron 26 etiquetas descriptivas del diagrama con su nombre de restricción para poder localizarlas sin ambigüedad; se conservaron sus asociaciones y cardinalidades. Resultado: cero diferencias en esos aspectos. Los campos condicionales siguen documentados en sus CHECK/triggers. Este contraste no certifica comprensión humana ni todas las combinaciones del negocio.
