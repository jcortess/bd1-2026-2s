
## 15. Protección histórica

Script: pruebas/09_proteccion_historica.sql.

Preparación: base instalada con los datos iniciales del proyecto.

Se comprueban modificaciones y eliminaciones de facultades y especialidades, así como el cierre válido de sus períodos de vigencia.

Los rechazos esperados se verifican mediante excepciones y mensajes específicos.

La prueba utiliza ROLLBACK y puede repetirse sobre los datos iniciales.

Evidencia: evidencias/Pruebas_Proteccion_Historica.txt.


## 16. Proceso P03. Estados y fecha prometida

- **Prueba funcional, casos negativos y atomicidad.** Se ejecutó `04_proceso_P03.sql`. Se verificaron el avance y el retroceso de estado, la reprogramación de promesas, el desempate por identificador, la cancelación, los rechazos I-01 a I-09 y la reversión ante un fallo parcial. La prueba terminó con `ROLLBACK`. Evidencia en [P03_Funcional.txt](../evidencias/P03_Funcional.txt).
- **Persistencia.** Se ejecutó `10_P03_persistencia.sql` y, desde otra conexión, `11_P03_verificar_persistencia.sql`. Se comprobó que el estado y las dos promesas de la orden 9005 quedaron guardados después del `COMMIT`. Evidencia en [P03_Persistencia_Verificacion.txt](../evidencias/P03_Persistencia_Verificacion.txt).
- **Concurrencia.** Se ejecutaron `P03_sesion_A.sql` y `P03_sesion_B.sql` en sesiones separadas. En la tercera sesión, `P03_observar_bloqueo.sql` capturó la espera de B por A. Tras ambos `COMMIT`, `P03_verificacion.sql` confirmó el historial de cambios y la cadena de promesas de la orden 9004. Evidencias en [P03_Bloqueo.txt](../evidencias/P03_Bloqueo.txt) y [P03_Concurrencia_Verificacion.txt](../evidencias/P03_Concurrencia_Verificacion.txt).
