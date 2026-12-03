# Uso de la IA

IA utilizada: Claude pro

Se utilizo para generar los codigos de sql: 01_esquemas, 02_datos, 03_consultas.sql, 04_rutinas, 05_pruebas. Tambien, se utilizo para  generar diagramas en mermaid del modelo relacional final y original. 

En cada codigo generado se le pidio un resumen de los cambios realizados, el cual el estudiante valido posteriormente, por lo que la IA realizo parcialmente Control_de_cambios.md por sus aportes en cada prompt. Pruebas.md fue mayormente hecho por la IA, como se describe en prompts utilizados. Tambien se uso la IA para que los markdown se vieran mas presentables, aunque se le indico que no modificara mucho el contenido.

Tambien se reutilizaron codigo sql del lab03, que en parte tambien fue creado con ayuda de IA y cuyo uso esta documentado en el lab03 de este repositorio.

El estudiante realizo Procesos_negocio.md, Defensa.md, la documentacion del modelo (excepto representacion en diagramas), el video, y tuvo la tarea de supervisar el trabajo realizado por la IA en cada SQL.

# Prompts utilizados

1. "01_esquema.sql tiene los esquemas en sql presentados en el lab03, sin cambios posteriores a esa entrega. cambios_esquemas tiene todos los cambios necesarios. necesito que me pases a PostgreSQL el modelo relacional final tomando en cuenta las interpretaciones de los datos en el diccionario de datos, las reglas, y los supuestos, y que me des una lista con todos los cambios realizados referente a 01_esquema." 

-Junto a este prompt se le agrego un txt con los cambios determinados por el estudiante al esquema original, y el modelo relacional final de esta entrega.

El resultado fue un 01_esquema.sql con todas las entidades del modelo relacional final, al que no se le tuvieron que realizar modificaciones.

2. "02_datos es otro codigo sql del lab03, en este se definen las filas de cada tabla para probar los distintos tipos de relaciones que se pueden presentar y probar casos limite. Estos se definieron con 01_esquema original antes de las modificaciones, entonces, necesito que adaptes este codigo para que funcione con las nuevas tablas. Necesito que ahora todas las tablas tengan filas, en especificaciones para 02_data.txt estan los casoos especiales que si o si me gustaria ver reflejados en el codigo sql resultante. en general, cada tabla debe tener 5 o mas filas. Cada modificacion respecto a los datos del lab03 debe ser registrada para Control_de_cambios.md, entonces tambien dame una lista de todos los cambios realizados respecto a 02_datos."

-Junto a este prompt se adjunto un txt con casos que debian ser reflejados en los datos nuevos, los cuales principalmente eran casos limite o de multiples relaciones (ej: un productor con varias fincas), y el 02_datos original

El resultado fue un 02_datos que presentaba al menos una fila para cada tabla, no se realizaron modificaciones.

3. "ahora necesito un codigo en sql llamado "tests" compuesto por varias pruebas que comprueben que no se violan las reglas de nulicidad mas relevantes (es decir, relaciones entre entidades) ni ninguna de las 19 reglas de negocio, ni los supuestos. Este codigo se usa como pruebas rapidas para verificar el correcto funcionamiento de las relaciones del modelo fisico. Cada prueba y estas indicaciones: "Cada prueba debe identificar: regla/proceso, estado inicial y preparación, acción ejecutada, resultado esperado definido antes de ejecutarla, resultado observado, consultas de comprobación y conclusión. Incluyan casos positivos, negativos, de frontera y concurrentes pertinentes a su negocio.

Comprueben valores y vínculos persistidos después de confirmar. Para un rechazo comprueben ausencia de efectos indebidos; para una operación multirregistro incluyan un fallo que permita verificar su atomicidad. Si las pruebas se revierten para ser repetibles, capturen primero el estado observable dentro de la transacción y expliquen el cierre. Incluyan además demostración de confirmación y lectura posterior cuando afirmen persistencia. No son suficientes mensajes preparados, resultados esperados copiados como observados o capturas sin acción reproducible.

Usen datos ficticios, coherentes y suficientes para distinguir resultados: por ejemplo dos contextos válidos diferentes para probar un cruce indebido. No usen información personal real. Los datos de una auditoría anterior pueden servir como antecedente, pero no sustituyen ejecutar y comprobar la versión actual.

Las pruebas negativas deben distinguir el rechazo correcto de otro error accidental. Un identificador inexistente no demuestra una regla temporal si la ejecución falla antes por referencia. El guion debe indicar cómo maneja errores esperados y cómo permite alcanzar el resto de las pruebas. No debe dejar transacciones abiertas ni depender de continuar manualmente sin explicación.".

-Junto a este prompt se le adjuntaron las pruebas del lab03.

El resultado fueron 246 pruebas, este codigo sql inicial hacia casi que una prueba por cada atributo de cada esquema, por eso se le pidio que las redujera a 38 que abarcaran las relaciones mas importantes y los procesos. Tras esta correccion, el resultado fue un tests.sql con 20 pruebas, 2 guiones sql de concurrencia, y un Pruebas.md que abarcaba las 20 pruebas realizadas.

El estudiante verifico la validez del resultado.

4. "te pase dos archivos, 1 de consultas y otro de rutinas, que pertenecen al lab03, otra vez, tienes que darme cada cambio realizado, o que consultas o rutinas conservaste en un .md para cada archivo, que sea facil de pasar despues a la tabla de Control_de_cambios.md. Necesito consultas y rutinas que permitan conocer la siguiente informacion (NOTA: asegurate de usar \echo para describir a manera de titulo cada consulta): 

Fincas y responsables durante un periodo.
Cultivos activos e historial de ciclos por finca.
Cosechas y lotes de cada ciclo.
Cantidades ofrecidas, recibidas, aceptadas y rechazadas.
Clasificaciones y responsables de inspección.
Cantidad disponible por producto, variedad y calidad.
Origen de los productos incluidos en un despacho.
Pedidos pendientes, parciales y completados.
Rechazos o devoluciones de compradores.
Participación de cada productor en los despachos vendidos."

-Junto a este prompt, como se menciona, se adjuntaron los sql del lab03.

EL resultado fueron dos archivos sql (03_consultas.sql y 04_rutinas.sql), el estudiante verifico el funcionamiento de ambos sql y que sus titulos funcionacen.

5. "Necesito que pases este diccionario, esta tabla de reglas y esta tabla de supuestos a markdown, como documentos separados. Respeta el formato de cada tabla, no modifiques ningun dato"

-Junto a este prompt se adjuntaron el diccionario original y final, las reglas y supuestos finales.

El resultado fue la traduccion de cada tabla al formato de markdown, el cual no se tuvo que modificar. Se decidio adjuntar los diccionarios y modelos originales para facilitar la comparacion en Control_de_cambios.md.

6. "estos son dos modelos relacionales, no realices cambios a ninguno de estos modelos que te mande. solamente representamelos en diagramas de mermaid, sin alterarlos, sin inventar datos, y verifica el diccionario de cada uno para que cada diagrama sea fiel al modelo relacional que representa."

-Junto a este prompt se le adjuntaron el modelo relacional original del proyecto 1 y el modelo relacional final de este proyecto

El resultado fueron diagramas en mermaid que representaban ambos modelos relacionales.

7. este mismo prompt se repitio para cada markdown: "para este markdown, quiero que lo reescribas para que se vea mas presentable para una entrega de un proyecto academico en un repositorio de github. No edites sus datos, no inventes informacion, nada mas hazlo mas presentable."
-Se le adjunto los markdown de Control_de_cambios, Defensa, Procesos_negocio y Evidencias. Pruebas.md ya venia en un formato parecido debido a que la IA participo mas en ese documento.


8. se le pidio asistencia con la estructura de Evidencias.md "Necesito que mejores este markdown de evidencias para una entrega academica, asegurandote que su estructura cumpla lo siguiente: "Registro documentado en .md de la ejecución de la versión entregada, resultados esperados/observados, errores, estados finales y conclusión, con las evidencias técnicas auxiliares referenciadas."."
-Junto a esto se le adjunto una version preliminar de Evidencias.md que contenia la suficiente informacion para que la IA mejorara la presentacion. Ademas, la IA lo complemento ejecutando los archivos finales en un cluster local de PostgreSQL 16.15 en Linux, y adjunto los logs de esa ejecucion como evidencias complementarias a las del estudiante.

9. Se le dio a la IA un guion de lo que el estudiante hiba a hacer en el video de la defensa y se le pidio que diera los comandos para hcar cada accion posible.
