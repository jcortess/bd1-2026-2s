# Resultados observados: integridad y procesos (PostgreSQL 17.11)

Ejecución real sobre contenedor nuevo Docker `postgres:17` (`PostgreSQL 17.11 (Debian 17.11-1.pgdg13+2)`), base limpia exclusiva `clinica_los_robles_test`. El guion `pruebas/05_integridad_procesos.sql` define el resultado esperado antes de cada acción, verifica la causa real del rechazo y compara mediante hash MD5 el contenido completo de las 18 tablas antes y después de cada rechazo (`estado_igual = t`). En los casos positivos, `estado_igual = f` indica que el cambio esperado se produjo y superó su consulta SQL booleana de comprobación (`cumple = t`). Al finalizar las lecturas, la transacción cierra con `ROLLBACK` sin dejar residuos.

> **Nota sobre diferencia observada respecto a PostgreSQL 18.0:** En PostgreSQL 17.11, los borrados bloqueados por `ON DELETE RESTRICT` (`P49` y `P57`) reportan SQLSTATE `23503` (`foreign_key_violation`), mientras que en PostgreSQL 18.0 reportaron `23001` (`restrict_violation`), coincidiendo en ambos motores el nombre exacto de la restricción verificada y la preservación íntegra del estado.

| ID | Regla / situación | Esperado | Observado | Estado igual | Cumple | Error real observado |
|---|---|---|---|---|---|---|
| D01 | Dominio documento | `23514` | `23514` | t | t | new row for relation "persona" violates check constraint "persona_tipo_documento_check" |
| D02 | Dominio contacto | `23514` | `23514` | t | t | new row for relation "medio_contacto" violates check constraint "medio_contacto_tipo_medio_check" |
| D03 | Dominio medico | `23514` | `23514` | t | t | new row for relation "medico" violates check constraint "medico_condicion_actual_check" |
| D04 | Dominio diagnostico | `23514` | `23514` | t | t | new row for relation "consulta_diagnostico_nm" violates check constraint "consulta_diagnostico_nm_condicion_check" |
| D05 | Dominio categoria | `23514` | `23514` | t | t | new row for relation "consulta_diagnostico_nm" violates check constraint "consulta_diagnostico_nm_tipo_categoria_check" |
| D06 | Dominio estado historial | `23514` | `23514` | t | t | new row for relation "historial_cambio_cita" violates check constraint "historial_cambio_cita_estado_resultante_check" |
| F01 | Contacto persona inexistente | `23503` | `23503` | t | t | insert or update on table "medio_contacto" violates foreign key constraint "medio_contacto_id_persona_fkey" |
| F02 | Paciente persona inexistente | `23503` | `23503` | t | t | insert or update on table "paciente" violates foreign key constraint "paciente_id_persona_fkey" |
| F03 | Medico persona inexistente | `23503` | `23503` | t | t | insert or update on table "medico" violates foreign key constraint "medico_id_persona_fkey" |
| F04 | Administrativo persona inexistente | `23503` | `23503` | t | t | insert or update on table "administrativo" violates foreign key constraint "administrativo_id_persona_fkey" |
| F05 | Responsable persona inexistente | `23503` | `23503` | t | t | insert or update on table "responsable_paciente_nm" violates foreign key constraint "responsable_paciente_nm_id_responsable_fkey" |
| F06 | Autorizacion medico inexistente | `23503` | `23503` | t | t | insert or update on table "medico_especialidad_nm" violates foreign key constraint "medico_especialidad_nm_id_medico_fkey" |
| F07 | Disponibilidad medico inexistente | `23503` | `23503` | t | t | insert or update on table "disponibilidad_medico" violates foreign key constraint "disponibilidad_medico_id_medico_fkey" |
| F08 | Seguimiento consulta inexistente | `23503` | `23503` | t | t | insert or update on table "recomendacion_seguimiento" violates foreign key constraint "recomendacion_seguimiento_id_consulta_origen_fkey" |
| F09 | Asociacion diagnostico inexistente | `23503` | `23503` | t | t | insert or update on table "consulta_diagnostico_nm" violates foreign key constraint "consulta_diagnostico_nm_codigo_diagnostico_fkey" |
| F10 | Tratamiento consulta inexistente | `23503` | `23503` | t | t | insert or update on table "tratamiento" violates foreign key constraint "tratamiento_id_consulta_fkey" |
| F11 | Cita especialidad inexistente | `23503` | `23503` | t | t | insert or update on table "cita" violates foreign key constraint "cita_id_especialidad_fkey" |
| P01 | AC-G01-P01-01/04 | `00000` | `00000` | f | t |  |
| P02 | AC-G01-P01-02 | `00000` | `00000` | f | t |  |
| P03 | AC-G01-P01-03 paciente | `23P01` | `23P01` | t | t | Traslape de agenda de paciente o médico |
| P04 | AC-G01-P01-03 medico | `23P01` | `23P01` | t | t | Traslape de agenda de paciente o médico |
| P05 | AC-G01-P01-02 especialidad | `23514` | `23514` | t | t | Médico sin habilitación vigente, condición activa o disponibilidad |
| P06 | G01-P01-L consecutivas | `00000` | `00000` | f | t |  |
| P07 | G01-P01-L duracion cero | `23514` | `23514` | t | t | new row for relation "cita" violates check constraint "cita_duracion_original_check" |
| P08 | G01-P01-L inicio habilitacion | `00000` | `00000` | f | t |  |
| P09 | G01-P01-L fin habilitacion inclusivo | `00000` | `00000` | f | t |  |
| P10 | G01-P01-L antes del inicio | `23514` | `23514` | t | t | Médico sin habilitación vigente, condición activa o disponibilidad |
| P100 | No invalidar atencion anterior tras desasignar agenda | `23514` | `23514` | t | t | Atención fuera de la habilitación histórica |
| P101 | G01-P03 llegada previa obligatoria | `23514` | `23514` | t | t | Debe registrarse primero la llegada del paciente para la cita 9105 |
| P102 | RN-23 seguimiento mantenido en UPDATE | `23514` | `23514` | t | t | Seguimiento de otro paciente o anterior a consulta origen |
| P103 | G01-P02-L coherencia llegada vs ausencia | `23514` | `23514` | t | t | No se marca ausencia cuando ya consta llegada del paciente |
| P104 | Unidad multirregistro tras IMMEDIATE | `00000` | `00000` | f | t |  |
| P11 | G01-P01-L despues del fin | `23514` | `23514` | t | t | Médico sin habilitación vigente, condición activa o disponibilidad |
| P12 | RN-07 fuera de horario | `23514` | `23514` | t | t | Médico sin habilitación vigente, condición activa o disponibilidad |
| P13 | RN-07 ausencia justificada en semilla | `23514` | `23514` | t | t | Médico sin habilitación vigente, condición activa o disponibilidad |
| P14 | RN-05/10 responsable no paciente | `00000` | `00000` | f | t |  |
| P15 | RN-05/10 solicitante incorrecto | `23514` | `23514` | t | t | Solicitante no es responsable habilitado del menor para la fecha propuesta |
| P16 | S-11 tercero puntual | `00000` | `00000` | f | t |  |
| P17 | S-11 excluyencia solicitante | `23514` | `23514` | t | t | new row for relation "cita" violates check constraint "cita_check" |
| P18 | AC-G01-P02-01 reprogramar | `00000` | `00000` | f | t |  |
| P19 | AC-G01-P02-02 solo medico | `00000` | `00000` | f | t |  |
| P20 | AC-G01-P02-04 cambio invalido atomico | `23P01` | `23P01` | t | t | Traslape de agenda de paciente o médico |
| P21 | G01-P02-I cambio a no habilitado | `23514` | `23514` | t | t | Médico sin habilitación vigente, condición activa o disponibilidad |
| P22 | G01-P02 concurrencia revision | `40001` | `40001` | t | t | Revisión desactualizada de cita 9101: esperada 2, actual 3 |
| P23 | AC-G01-P02-03 cancelar | `00000` | `00000` | f | t |  |
| P24 | G01-P02-L ausencia distinta | `00000` | `00000` | f | t |  |
| P25 | RN-27 terminal documentado | `23514` | `23514` | t | t | La cita finalizada 9102 se conserva sin reabrir |
| P26 | RN-15 motivo obligatorio | `23514` | `23514` | t | t | Cancelación/reprogramación requiere motivo |
| P27 | RN-15 actor interno | `23503` | `23503` | t | t | Administrativo desconocido: 999999 |
| P28 | G01-P03 llegada | `00000` | `00000` | f | t |  |
| P29 | AC-G01-P03-01/04 consulta por cita | `00000` | `00000` | f | t |  |
| P30 | AC-G01-P03-01 urgencia mismo paciente | `00000` | `00000` | f | t |  |
| P31 | G01-P03-L reintento exacto | `00000` | `00000` | t | t |  |
| P32 | G01-P03-L otra atencion misma cita | `23514` | `23514` | t | t | La cita 9101 en estado Atendida no admite nueva consulta |
| P33 | G01-P02-L cancelar atendida | `23514` | `23514` | t | t | La cita finalizada 9101 se conserva sin reabrir |
| P34 | AC-G01-P03-03 cancelada | `23514` | `23514` | t | t | La cita 9102 en estado Cancelada no admite nueva consulta |
| P35 | AC-G01-P03-03 ausente | `23514` | `23514` | t | t | La cita 9103 en estado Ausente no admite nueva consulta |
| P36 | AC-G01-P03-02 cita inexistente | `23503` | `23503` | t | t | Cita desconocida: 999999 |
| P37 | Preparacion fallo compuesto | `00000` | `00000` | f | t |  |
| P38 | AC-G01-P03-02 paciente distinto existente | `23514` | `23514` | t | t | Paciente/médico de consulta no coincide con cita |
| P39 | AC-G01-P03-04 atomicidad tras UPDATE cita | `23502` | `23502` | t | t | null value in column "resumen_general" of relation "consulta" violates not-null constraint |
| P40 | AC-G01-P03-02 paciente inexistente | `23503` | `23503` | t | t | insert or update on table "consulta" violates foreign key constraint "consulta_id_paciente_fkey" |
| P41 | RN-19 version nueva | `00000` | `00000` | f | t |  |
| P42 | RN-19 no sobrescribir historia | `23514` | `23514` | t | t | No se sobrescribe ni elimina una nota; registre una nueva versión |
| P43 | RN-19 no eliminar historia | `23514` | `23514` | t | t | No se sobrescribe ni elimina una nota; registre una nueva versión |
| P44 | RN-19 unica vigente | `23514` | `23514` | t | t | Debe existir exactamente una versión vigente: la última |
| P45 | RN-19 revision de nota | `40001` | `40001` | t | t | Versión clínica desactualizada |
| P46 | Defecto docente Lab03 A2 | `23503` | `23503` | t | t | insert or update on table "tratamiento_diagnostico_nm" violates foreign key constraint "tratamiento_diagnostico_nm_id_consulta_codigo_diagnostico_fkey" |
| P47 | Contexto completo tratamiento-consulta | `23503` | `23503` | t | t | insert or update on table "tratamiento_diagnostico_nm" violates foreign key constraint "tratamiento_diagnostico_nm_id_tratamiento_id_consulta_fkey" |
| P48 | Contexto mantenido en UPDATE | `23503` | `23503` | t | t | insert or update on table "tratamiento_diagnostico_nm" violates foreign key constraint "tratamiento_diagnostico_nm_id_consulta_codigo_diagnostico_fkey" |
| P49 | Diagnostico referido no se elimina | `23503 / 23001` | `23503` | t | t | update or delete on table "consulta_diagnostico_nm" violates foreign key constraint "tratamiento_diagnostico_nm_id_consulta_codigo_diagnostico_fkey" on table "tratamiento_diagnostico_nm" |
| P50 | Reutilizacion sustitucion herencia | `00000` | `00000` | f | t |  |
| P51 | Sustitucion rollback tras UPDATE | `23514` | `23514` | t | t | new row for relation "tratamiento" violates check constraint "tratamiento_tipo_tratamiento_check" |
| P52 | Sustitucion estado invalido | `P0001` | `P0001` | t | t | Operación rechazada: No se puede sustituir un tratamiento en estado "Completado". Solo se sustituyen tratamientos Planificados o Iniciados. |
| P53 | Sustitucion otro paciente | `23514` | `23514` | t | t | Sustitución con paciente, estado o cronología incoherente |
| P54 | RN-22/23 seguimiento valido | `00000` | `00000` | f | t |  |
| P55 | Seguimiento cruza paciente existente | `23514` | `23514` | t | t | Seguimiento de otro paciente o anterior a consulta origen |
| P56 | RN-04 cambiar contacto conserva expediente | `00000` | `00000` | f | t |  |
| P57 | Persona referida no se borra | `23503 / 23001` | `23503` | t | t | update or delete on table "persona" violates foreign key constraint "paciente_id_persona_fkey" on table "paciente" |
| P58 | RN-15 historia inmutable | `23514` | `23514` | t | t | El antecedente historial_cambio_cita es inmutable |
| P59 | RN-14 cita no se borra | `23514` | `23514` | t | t | Una cita no se elimina |
| P60 | Autorizacion no traslapa | `23514` | `23514` | t | t | Períodos de autorización superpuestos |
| P61 | Responsable periodo no traslapa | `23514` | `23514` | t | t | Períodos de responsable superpuestos |
| P62 | Responsable requiere contacto | `23514` | `23514` | t | t | Responsable vigente sin medio de contacto |
| P63 | Paciente menor requiere vinculo | `23514` | `23514` | t | t | Paciente menor sin responsable vigente |
| P64 | Fecha futura invalida | `23514` | `23514` | t | t | Fecha de nacimiento futura |
| P65 | Fecha imposible dominio DATE | `22008` | `22008` | t | t | date/time field value out of range: "2026-02-30" |
| P66 | Disponibilidad campos condicionales | `23514` | `23514` | t | t | new row for relation "disponibilidad_medico" violates check constraint "disponibilidad_medico_check1" |
| P67 | Disponibilidad cambio no invalida cita | `23514` | `23514` | t | t | Médico sin habilitación vigente, condición activa o disponibilidad |
| P68 | Habilitacion conserva atencion anterior | `23514` | `23514` | t | t | Atención fuera de la habilitación histórica |
| P69 | S-08 cierre desasigna futura con historia | `00000` | `00000` | f | t |  |
| P70 | Fecha fin tratamiento anterior | `23514` | `23514` | t | t | new row for relation "tratamiento" violates check constraint "tratamiento_check1" |
| P71 | Cantidad sesiones extrema | `23514` | `23514` | t | t | new row for relation "tratamiento" violates check constraint "tratamiento_cantidad_sesiones_check" |
| P72 | Instrucciones obligatorias | `23502` | `23502` | t | t | null value in column "instrucciones" of relation "tratamiento" violates not-null constraint |
| P73 | Version fuera de dominio | `40001` | `40001` | t | t | Versión clínica desactualizada |
| P74 | Referencia nota inexistente | `23503` | `23503` | t | t | insert or update on table "observacion_clinica" violates foreign key constraint "observacion_clinica_id_consulta_fkey" |
| P75 | Notas y calculo Lab03 conservados | `00000` | `00000` | t | t |  |
| P76 | Recomendacion pendiente distinta de cita | `00000` | `00000` | t | t |  |
| P77 | Estado atendida no manual | `23514` | `23514` | t | t | Estado manual no permitido; Atendida requiere registrar consulta |
| P78 | Consulta inmutable | `23514` | `23514` | t | t | El antecedente consulta es inmutable |
| P79 | Responsable historico no borrable | `23514` | `23514` | t | t | Se conserva la vigencia histórica; cierre el período |
| P80 | Autorizacion historica no borrable | `23514` | `23514` | t | t | Se conserva la vigencia histórica; cierre el período |
| P81 | Frontera 18 anios exactos | `00000` | `00000` | f | t |  |
| P82 | Frontera un dia antes de 18 | `23514` | `23514` | t | t | Solicitante no es responsable habilitado del menor para la fecha propuesta |
| P83 | Fin vigencia responsable invalido | `23514` | `23514` | t | t | new row for relation "responsable_paciente_nm" violates check constraint "responsable_paciente_nm_check1" |
| P84 | Fin vigencia autorizacion invalido | `23514` | `23514` | t | t | new row for relation "medico_especialidad_nm" violates check constraint "medico_especialidad_nm_check" |
| P85 | Codigo administrativo obligatorio | `23514` | `23514` | t | t | new row for relation "administrativo" violates check constraint "administrativo_codigo_administrativo_check" |
| P86 | Nombre especialidad obligatorio | `23514` | `23514` | t | t | new row for relation "especialidad" violates check constraint "especialidad_nombre_especialidad_check" |
| P87 | Dominio vinculo | `23514` | `23514` | t | t | La identidad y el contenido del período histórico se conservan |
| P88 | Diagnostico descripcion obligatoria | `23502` | `23502` | t | t | null value in column "descripcion_diagnostico" of relation "diagnostico" violates not-null constraint |
| P89 | Consulta texto no vacio | `23514` | `23514` | t | t | new row for relation "consulta" violates check constraint "consulta_motivo_clinico_check" |
| P90 | Nota contenido no vacio | `23514` | `23514` | t | t | new row for relation "observacion_clinica" violates check constraint "observacion_clinica_contenido_observacion_check" |
| P91 | Recomendacion fecha finita | `23514` | `23514` | t | t | new row for relation "recomendacion_seguimiento" violates check constraint "recomendacion_seguimiento_fecha_sugerida_check" |
| P92 | Identidad compuesta incompleta | `23502` | `23502` | t | t | null value in column "id_consulta" of relation "tratamiento_diagnostico_nm" violates not-null constraint |
| P93 | Cita cambio de paciente prohibido | `23514` | `23514` | t | t | La solicitud original y su contexto son inmutables |
| P94 | Historia agregado ficticio detectable | `23514` | `23514` | t | t | Estado actual e historia no coinciden |
| P95 | No perder ultima habilitacion vigente | `23514` | `23514` | t | t | Médico sin habilitación vigente, condición activa o disponibilidad |
| P96 | Duracion negativa | `23514` | `23514` | t | t | new row for relation "cita" violates check constraint "cita_duracion_original_check" |
| P97 | Auto sustitucion | `23514` | `23514` | t | t | new row for relation "tratamiento" violates check constraint "tratamiento_check" |
| P98 | Sin reemplazo ficticio | `23514` | `23514` | t | t | Tratamiento sustituido sin reemplazo |
| P99 | Cierre historico conserva atenciones legitimas | `00000` | `00000` | f | t |  |
| U01 | Identidad persona | `23505` | `23505` | t | t | duplicate key value violates unique constraint "persona_pkey" |
| U02 | Identidad medio_contacto | `23505` | `23505` | t | t | duplicate key value violates unique constraint "medio_contacto_pkey" |
| U03 | Identidad paciente | `23505` | `23505` | t | t | duplicate key value violates unique constraint "paciente_pkey" |
| U04 | Identidad medico | `23505` | `23505` | t | t | duplicate key value violates unique constraint "medico_pkey" |
| U05 | Identidad administrativo | `23505` | `23505` | t | t | duplicate key value violates unique constraint "administrativo_pkey" |
| U06 | Identidad responsable_paciente_nm | `23505` | `23505` | t | t | duplicate key value violates unique constraint "responsable_paciente_nm_pkey" |
| U07 | Identidad especialidad | `23505` | `23505` | t | t | duplicate key value violates unique constraint "especialidad_pkey" |
| U08 | Identidad medico_especialidad_nm | `23505` | `23505` | t | t | duplicate key value violates unique constraint "medico_especialidad_nm_pkey" |
| U09 | Identidad disponibilidad_medico | `23505` | `23505` | t | t | duplicate key value violates unique constraint "disponibilidad_medico_pkey" |
| U10 | Identidad historial_cambio_cita | `23505` | `23505` | t | t | duplicate key value violates unique constraint "historial_cambio_cita_pkey" |
| U11 | Identidad consulta | `23505` | `23505` | t | t | duplicate key value violates unique constraint "consulta_pkey" |
| U12 | Identidad recomendacion_seguimiento | `23505` | `23505` | t | t | duplicate key value violates unique constraint "recomendacion_seguimiento_pkey" |
| U13 | Identidad diagnostico | `23505` | `23505` | t | t | duplicate key value violates unique constraint "diagnostico_pkey" |
| U14 | Identidad consulta_diagnostico_nm | `23505` | `23505` | t | t | duplicate key value violates unique constraint "consulta_diagnostico_nm_pkey" |
| U15 | Identidad tratamiento | `23505` | `23505` | t | t | duplicate key value violates unique constraint "tratamiento_pkey" |
| U16 | Identidad tratamiento_diagnostico_nm | `23505` | `23505` | t | t | duplicate key value violates unique constraint "tratamiento_diagnostico_nm_pkey" |
| U17 | Identidad CITA | `23505` | `23505` | t | t | duplicate key value violates unique constraint "cita_pkey" |
| U18 | Identidad version clinica | `23514` | `23514` | t | t | La nueva versión debe ser vigente y consecutiva |
| U19 | Documento alternativo | `23505` | `23505` | t | t | duplicate key value violates unique constraint "persona_tipo_documento_num_documento_key" |
| U20 | Codigo profesional alternativo | `23505` | `23505` | t | t | duplicate key value violates unique constraint "medico_codigo_profesional_key" |
| U21 | Nombre especialidad alternativo | `23505` | `23505` | t | t | duplicate key value violates unique constraint "especialidad_nombre_especialidad_key" |

Resumen producido por PostgreSQL 17.11:

```text
U21  | Nombre especialidad alternativo                       | 23505       | 23505     | duplicate key value violates unique constraint "especialidad_nombre_especialidad_key"                                                                                                      | t            | t
(142 rows)

 total | cumplen | fallan
-------+---------+--------
   142 |     142 |      0
(1 row)

DO
ROLLBACK
```
