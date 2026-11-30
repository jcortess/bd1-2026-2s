# Modelo relacional final
Este modelo corresponde al resultado de modificar el modelo inicial segun las observaciones realizadas por el profesor
PRODUCTOR_ASOCIADO (productor_id PK, nombre NOT NULL, fecha_de_afiliacion NOT NULL, condición NOT NULL)
TELEFONO_PRODUCTOR (telefono PK, productor_id FK -> PRODUCTOR_ASOCIADO.productor_id NOT NULL)
CORREO_PRODUCTOR (correo PK, productor_id FK -> PRODUCTOR_ASOCIADO.productor_id NOT NULL)

FINCA (finca_id PK, productor_id FK -> PRODUCTOR_ASOCIADO.productor_id NOT NULL, provincia NOT NULL, cantón NOT NULL, distrito NOT NULL, indicacion_especifica NOT NULL, area_aproximada NOT NULL, responsable_id FK -> RESPONSABLE_FINCA.responsable_id NULL)
RESPONSABLE_FINCA (responsable_id PK, nombre NOT NULL)
TELEFONO_RESPONSABLE_FINCA (telefono PK, responsable_id FK -> RESPONSABLE_FINCA.responsable_id NOT NULL)
CORREO_RESPONSABLE_FINCA (correo PK, responsable_id FK -> RESPONSABLE_FINCA.responsable_id NOT NULL)

HISTORIAL_RESPONSABLES (historial_responsables_id PK, finca_id FK -> FINCA.finca_id UNIQUE NOT NULL)
REGISTRO_EN_HISTORIAL_DE_RESPONSABLES (responsable_id PK FK -> RESPONSABLE_FINCA.responsable_id, historial_responsables_id PK FK -> HISTORIAL_RESPONSABLES.historial_responsables_id, fecha_de_ingreso_como_responsable NOT NULL, fecha_de_salida_como_responsable NULL)

HISTORIAL_DE_CICLOS (id_historial_ciclos PK, finca_id FK -> FINCA.finca_id UNIQUE NOT NULL, UNIQUE (id_historial_ciclos, finca_id))

CICLO (ciclo_id PK, finca_id FK -> FINCA.finca_id NOT NULL, id_historial_ciclos NOT NULL, producto NOT NULL, variedad NOT NULL, fecha_de_siembra NOT NULL, area_utilizada NOT NULL, fecha_estimada_de_cosecha NOT NULL, situación NOT NULL, FK (id_historial_ciclos, finca_id) -> HISTORIAL_DE_CICLOS (id_historial_ciclos, finca_id))
COSECHA (cosecha_id PK, ciclo_id FK -> CICLO.ciclo_id NOT NULL, lote_id FK -> LOTE.lote_id UNIQUE NOT NULL, responsable_id FK -> RESPONSABLE_FINCA.responsable_id NOT NULL, fecha_de_cosecha NOT NULL, cantidad_obtenida NOT NULL, unidad NOT NULL, valoracion_inicial NOT NULL)
LOTE (lote_id PK, cantidad_original_de_producto NOT NULL, cantidad_disponible NOT NULL)


RECEPCIONISTA (id_recepcionista PK, nombre NOT NULL)
TELEFONO_RECEPCIONISTA (telefono PK, id_recepcionista FK -> RECEPCIONISTA.id_recepcionista NOT NULL)
CORREO_RECEPCIONISTA (correo PK, id_recepcionista FK -> RECEPCIONISTA.id_recepcionista NOT NULL)

ENTREGA (id_entrega PK, id_recepcionista FK -> RECEPCIONISTA.id_recepcionista NOT NULL, fecha_en_que_se_recibio NOT NULL)
ENTREGA_LOTE (id_entrega PK FK -> ENTREGA.id_entrega, lote_id PK FK -> LOTE.lote_id, cantidad_recibida NOT NULL)


RESULTADO (resultado_id PK, id_entrega NOT NULL, lote_id NOT NULL, empleado_id FK -> EMPLEADO.empleado_id NOT NULL, cantidad_clasificada NOT NULL, unidad NOT NULL, calidad NOT NULL, resolucion NOT NULL, FK (id_entrega, lote_id) -> ENTREGA_LOTE (id_entrega, lote_id))
(la FK compuesta (id_entrega, lote_id) vincula cada resultado con el lote específico que se clasifica dentro de la entrega)
OBSERVACION (num_observacion PK, resultado_id PK FK -> RESULTADO.resultado_id, descripcion NOT NULL)

EMPLEADO (empleado_id PK, nombre NOT NULL, area_de_responsabilidad NOT NULL)
TELEFONO_EMPLEADO (telefono PK, empleado_id FK -> EMPLEADO.empleado_id NOT NULL)
CORREO_EMPLEADO (correo PK, empleado_id FK -> EMPLEADO.empleado_id NOT NULL)

COMPRADOR (comprador_id PK, nombre NOT NULL, razon_social NULL)
TELEFONO_COMPRADOR (telefono PK, comprador_id FK -> COMPRADOR.comprador_id NOT NULL)
CORREO_COMPRADOR (correo PK, comprador_id FK -> COMPRADOR.comprador_id NOT NULL)
DIRECCION_ENTREGA (num_direccion PK, comprador_id PK FK -> COMPRADOR.comprador_id, provincia NOT NULL, cantón NOT NULL, distrito NOT NULL, indicacion_especifica NOT NULL)

SOLICITUD_DE_COMPRA (solicitud_id PK, comprador_id FK -> COMPRADOR.comprador_id NOT NULL, variedad_aceptable NOT NULL, producto_aceptable NOT NULL, calidad_deseada NOT NULL, cantidad_requerida NOT NULL, unidad NOT NULL, fecha_requerida NOT NULL, precio_acordado NOT NULL)
PEDIDO (id_pedido PK, solicitud_id FK -> SOLICITUD_DE_COMPRA.solicitud_id UNIQUE NOT NULL, estado NOT NULL)

DESPACHO (despacho_id PK, id_pedido FK -> PEDIDO.id_pedido NOT NULL, empleado_id FK -> EMPLEADO.empleado_id NOT NULL, fecha_en_que_se_realizo NOT NULL, dirección NOT NULL)
DESPACHO_LOTE (despacho_id PK FK -> DESPACHO.despacho_id, lote_id PK FK -> LOTE.lote_id, cantidad_tomada NOT NULL)
(DESPACHO_LOTE separa de DESPACHO la cantidad tomada de cada lote: los datos generales del despacho dependen solo de despacho_id, y cantidad_tomada depende de (despacho_id, lote_id))
RECHAZO_DE_DESPACHO (despacho_id PK FK -> DESPACHO.despacho_id, comprador_id FK -> COMPRADOR.comprador_id NOT NULL, cantidad_rechazada NOT NULL, motivo NOT NULL, resolucion NULL)
PERDIDA (id_perdida PK, lote_id PK FK -> LOTE.lote_id, empleado_id FK -> EMPLEADO.empleado_id NOT NULL, fecha_cuando_se_registro NOT NULL, cantidad_perdida NOT NULL, motivo_de_la_perdida NOT NULL)
