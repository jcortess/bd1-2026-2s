# Modelo relacional original

Este modelo corresponde a la primera entrega del proyecto 1 de bases de datos

PRODUCTOR_ASOCIADO (productor_id PK, nombre NOT NULL, fecha_de_afiliacion NOT NULL, condición NOT NULL)
TELEFONO_PRODUCTOR (telefono PK, productor_id PK FK -> Productor_Asociado.productor_id) 
CORREO_PRODUCTOR (correo PK, productor_id PK FK -> PRODUCTOR_ASOCIADO.productor_id)

FINCA (productor_id PK FK -> PRODUCTOR_ASOCIADO.productor_id,
finca_id PK, provincia NOT NULL, cantón NOT NULL, distrito NOT NULL, Indicacion_especifica NOT NULL, área aproximada NOT NULL,
responsable_id FK -> RESPONSABLE_FINCA.responsable_id NULL)  

RESPONSABLE_FINCA (responsable_id PK, nombre NOT NULL)
TELEFONO_RESPONSABLE_FINCA (telefono PK, responsable_id PK FK -> RESPONSABLE_FINCA.responsable_id)
CORREO_RESPONSABLE_FINCA (correo PK, responsable_id PK FK -> RESPONSABLE_FINCA.responsable_id)

HISTORIAL_RESPONSABLES (historial_responsables_id PK, 
finca_id PK FK -> FINCA.finca_id UNIQUE)

REGISTRO_EN_HISTORIAL_DE_RESPONSABLES (
responsable_id PK FK -> RESPONSABLE_FINCA.responsable_id NOT NULL, 
historial_responsables_id PK FK -> HISTORIAL_RESPONSABLES.historial_responsables_id,
fecha_de_ingreso_como_responsable NOT NULL, fecha_de_salida_como_responsable NULL)

CICLO (ciclo_id PK, finca_id PK FK -> FINCA.finca_id, producto NOT NULL, variedad NOT NULL, fecha_de_siembra, area_utilizada NOT NULL,
fecha_estimada_de_cosecha NOT NULL, situación NOT NULL)

COSECHA (cosecha_id PK, ciclo_id PK FK -> CICLO.ciclo_id,
lote_id FK -> LOTE.lote_id NOT NULL, finca_id PK FK -> CICLO.finca_id,
responsable_id FK -> RESPONSABLE_FINCA.responsable_id NOT NULL,
fecha_de_cosecha NOT NULL, cantidad_obtenida NOT NULL, unidad NOT NULL, valoracion_inicial NOT NULL)

LOTE (lote_id PK, id_entrega FK -> ENTREGA.id_entrega NOT NULL, cantidad_original_de_cosechas NOT NULL, cantidad_inicialmente_ofrecida NOT NULL, cantidad_de_cosechas_disponible)

HISTORIAL_DE_CICLOS (id_historial_ciclos PK, finca_id PK FK -> FINCA.finca_id UNIQUE)

REGISTRO_HISTORIAL_CICLOS (ciclo_id PK FK -> CICLO.ciclo_id,
id_historial_ciclos PK FK -> HISTORIAL_DE_CICLOS. id_historial_ciclos)

RECEPCIONISTA (id_recepcionista PK, nombre NOT NULL)
TELEFONO_RECEPCIONISTA (telefono PK, id_recepcionista PK FK -> RECEPCIONISTA.id_recepcionista)
CORREO_RECEPCIONISTA (correo PK, id_recepcionista PK FK -> RECEPCIONISTA.id_recepcionista)

ENTREGA (id_entrega PK, id_recepcionista FK -> RECEPCIONISTA.id_recepcionista NOT NULL, fecha_en_que_se_recibio NOT NULL, lotes_presentados NOT NULL)
RESULTADO (resultado_id PK, id_entrega PK FK -> ENTREGA.id_entrega, empleado_id FK -> EMPLEADO.empleado_id, cantidad NOT NULL, unidad NOT NULL, calidad NOT NULL, resolucion NOT NULL)
OBSERVACION (num_observacion PK, resultado_id PK FK -> RESULTADO.resultado_id, descripcion)
EMPLEADO (empleado_id PK, nombre NOT NULL, area_de_responsabilidad NOT NULL)
TELEFONO_EMPLEADO (telefono PK, empleado_id PK FK -> EMPLEADO.empleado_id)
CORREO_EMPLEADO (correo PK, empleado_id PK FK -> EMPLEADO.empleado_id)

COMPRADOR (comprador_id PK, nombre NOT NULL, razon_social  NULL)
TELEFONO_COMPRADOR (telefono PK, comprador_id PK FK -> COMPRADOR.comprador_id)
CORREO_COMPRADOR (correo PK, comprador_id PK FK -> COMPRADOR.comprador_id)

DIRECCION_ENTREGA (num_direccion PK, comprador_id PK FK -> COMPRADOR.comprador_id, provincia NOT NULL, cantón NOT NULL, distrito NOT NULL, indicacion_especifica NOT NULL)

SOLICITUD_DE_COMPRA (solicitud_id PK, comprador_id PK FK -> COMPRADOR.comprador_id, variedad_aceptable NOT NULL, producto_aceptable NOT NULL, calidad_deseada NOT NULL, cantidad_requerida NOT NULL, unidad NOT NULL, fecha_requerida NOT NULL, precio_acordado NOT NULL)
PEDIDO (id_pedido PK, solicitud_id PK FK -> SOLICITUD_DE_COMPRA.solicitud_id, estado NOT NULL)

DESPACHO (despacho_id PK, id_pedido PK FK -> PEDIDO.id_pedido, lote_id PK FK -> LOTE.lote_id,  empleado_id FK -> EMPLEADO.empleado_id NOT NULL, fecha_en_que_se_realizo NOT NULL, dirección NOT NULL, cantidad_tomada NOT NULL)
RECHAZO_DE_DESPACHO(comprador_id PK FK -> COMPRADOR.comprador_id, 
despacho_id PK FK -> DESPACHO.despacho_id, cantidad_rechazada NOT NULL, motivo NOT NULL, resolucion NULL)
PERDIDA(id_perdida PK, lote_id PK  FK -> LOTE.lote_id, empleado_id FK -> EMPLEADO.empleado_id NOT NULL, fecha_cuando_se_registro NOT NULL, cantidad_perdida NOT NULL, motivo_de_la_perdida NOT NULL)

