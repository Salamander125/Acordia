# Acordia — Plan de árboles

> Se trabaja **árbol a árbol, no el bosque entero**. Un árbol se planta entero
> o no se planta: al terminarlo la app sigue arrancando, los tests están en
> verde y hay algo nuevo que se puede usar.

**Documento hermano obligatorio:** [LICENCIAS.md](LICENCIAS.md). Ninguna
dependencia ni fuente de datos entra en el proyecto sin pasar antes por ahí.

Revisión: diciembre de 2026. Sustituye a los árboles 0, 1 y 2 y a la primera
versión de este plan.

---

## 1. Las tres decisiones que mandan sobre todo lo demás

### El móvil es la plataforma principal

La app se piensa para el teléfono. El PC queda como **modo precisión**, para
cuando se quiera entrar con el Ampero y señal limpia.

Esto no complica el proyecto, **lo simplifica**: el aviso de que capturar
audio era arriesgado era específico de Flutter en escritorio, que es la
plataforma peor servida. En móvil es su terreno natural. Y resuelve lo que
importaba: coges el teléfono y toques, sin cables ni interfaz.

**Android antes que iOS**, por un motivo práctico y no negociable: compilar
para iOS exige un Mac. Android cuesta 25 $ una vez; Apple, 99 $ al año más el
Mac. Android primero, iOS cuando tenga sentido.

### La app se va a publicar y a monetizar

95 % gratis. Pago único de por vida para desbloquear extras, más un bote de
propinas. **Sin suscripción y sin anuncios.**

Nunca de pago: **el afinador, el metrónomo y la práctica básica.**

Eso ya no es una idea suelta: condiciona qué dependencias se pueden usar y
obliga a cosas concretas antes de publicar. Todo eso está en
[LICENCIAS.md](LICENCIAS.md).

### Las canciones se quedan sin API

Investigadas una por una, **todas las fuentes gratuitas se caen** en una app
comercial: Deezer es no comercial salvo acuerdo, las letras tienen derechos de
autor, la API de Songsterr está prohibida por su propio `robots.txt`, y
MusicBrainz cuesta 100 $/mes en una app publicada.

Así que el usuario escribe título y artista, **igual que ahora**. Riesgo
legal cero, trabajo cero. La sección de canciones se queda con las ideas
apuntadas pero baja de prioridad.

---

## 2. Dónde estamos

**Hecho y funcionando** (Windows y Android, ~7.000 líneas, 70 tests en verde):

- Base de acordes de guitarra y piano con posiciones, digitaciones y cejillas.
- Diagramas propios de mástil y teclado.
- Teoría: 12 tónicas × 28 cualidades en 6 familias.
- Entrenador con 3 modos, configurado en un flujo de 3 pasos.
- Identidad visual propia: paleta a mano, tipografías empaquetadas, fondo
  animado, intro del logo, transición de página propia.
- Reacciones en la práctica: racha, partículas y ~90 comentarios en 15
  situaciones.
- Bloc de canciones básico con enlaces y notas.

**Lo que no existe:** nada de audio de entrada, nada de base de datos, nada de
progreso persistente, y los modos están cableados a mano.

---

## 3. Las cuatro secciones

| Sección | Qué es | Estado |
|---|---|---|
| **A — Canciones** | Lo que quieres aprender | Parcial, aparcada |
| **B — Entrenar** | Instrumentos y modos de juego | Parcial |
| **C — Herramientas** | Afinador, metrónomo, diccionario | Sin empezar |
| **D — Progreso** | Racha, puntos débiles, récords, logros | Sin empezar |

---

## 4. Orden de los árboles

```
    3 Móvil primero
          │
    ┌─────┴─────┐
    │           │
4 Persistencia  5 Arquitectura        (los dos son Dart puro:
    (BDD)       de ejercicios          no dependen de plataforma)
    │           │
    └─────┬─────┘
          │
    6 Las cuatro secciones
          │
    7 AUDIO I — captura + AFINADOR  ← el árbol de riesgo
          │
          ├──── 8 Notas sueltas (4 modos)
          │
          ├──── 9 AUDIO II — ataques + metrónomo (4 modos)
          │
          └──── 10 AUDIO III — acordes (3 modos)
                      │
            ◆ HITO: publicar v1.0 gratis ◆
                      │
          ┌───────────┼───────────┐
          │           │           │
    11 Progreso   12 Pagos    13 Cancionero
       (D)                      (A, opcional)
          │
    14 Más instrumentos  →  15 Voz
```

---

## 5. Los árboles

### Árbol 3 — Móvil primero · **hecho**

**Fue primero porque todo lo que se construya después es interfaz**, y hacerla
con forma de escritorio para rehacerla luego es trabajo tirado.

**Lo que entró:**

- **Corre en Android** (`com.acordia.app`), emulador de API 36.
- **Tests a tamaño de móvil** a 360×640 y 390×844, recorriendo configuración,
  inicio y práctica. Sacaron **seis desbordes** que en una ventana de
  escritorio no aparecían nunca. El peor: la barra de pasos se salía 227 px.
- **La barra de pasos se adapta**: en móvil deja los números 1-2-3 y baja el
  nombre del paso actual debajo. Los tres nombres completos no caben de
  ninguna manera en 360 px.
- **Botones que ceden**: los rótulos se recortan antes que romper la fila, y
  el principal se estira al ancho cuando hay poco sitio.
- **El fondo animado, partido en dos capas.** Las cuerdas y la marca de agua
  no se mueven, así que se pintan una vez y se quedan en caché; antes se
  repintaban sesenta veces por segundo para dejarlas donde estaban. Los focos
  pasan a doce repintados por segundo: tardan 44 s en dar la vuelta, así que
  entre dos fotogramas a 60 fps se desplazaban menos de un píxel. Cuesta la
  quinta parte y a la vista es idéntico.
- **Respeta "reducir movimiento"** del sistema: el fondo se queda quieto.
- **Toque háptico** en cada pulsación, y con intensidad según lo que pasa al
  puntuar: fuerte en un acierto rápido, seco al agotarse el tiempo. En una
  pantalla táctil esto es la mitad de la sensación que buscábamos.
- **Color por instrumento** (ver abajo).
- **Arreglada la barra superior de la práctica**: el fondo envuelve ahora al
  `Scaffold` en vez de vivir dentro del `body`. Metido dentro no pintaba
  detrás de la barra, y como el `Scaffold` es transparente, abierta como ruta
  propia salía negra con el título encima sin contraste. Esto no lo vio
  ningún test: se vio ejecutándola.

### El color de cada instrumento

Cada instrumento manda en su sección: su color tiñe **toda la interfaz** —fondo
incluido, no solo las tarjetas—, así que de un vistazo sabes dónde estás sin
leer nada. Al elegirlo, el color hace una transición suave (`AnimatedTheme`);
al salir, vuelve el ámbar de la casa.

Esto no se pinta a mano en cada widget: el color vive en el tema, en una
extensión (`AppColors`) que lleva fondo, trama, focos y acento, más el `primary`
de Material. Envolver una pantalla en `Theme(data: themeFor(skin: ...))` la
re-tiñe entera, porque todo widget ya leía el color del tema. Una sola fuente de
verdad, cero `skinOf()` desperdigado.

| Instrumento | Color | Por qué |
|---|---|---|
| **Guitarra** | Ámbar | Es el color de la marca y el instrumento con el que nació Acordia |
| **Bajo** | Violeta | Hermano de la guitarra, pero más abajo |
| **Piano** | Azul | Marfil y laca |
| **Batería** | Naranja | El más físico de los cuatro |

El verde agua se queda **libre a propósito**, reservado para la voz y las
herramientas.

Los tonos no están elegidos a ojo: son el valor más vivo de cada familia que
todavía llega a **4.5:1 de contraste** con el texto que lleva encima y a más
de 3:1 contra el fondo. El violeta y el azul que puse primero daban 3.99 y
3.59, por debajo de la norma, y hubo que oscurecerlos. Hay un test que lo
comprueba, así que retocarlos "porque se ve mejor" lo pondrá en rojo.

El bajo y la batería ya tienen su color escrito aunque todavía no existan como
instrumentos: cuando entren en el Árbol 14, el color está esperando.

**Casa ordenada (lo que se hizo de paso):**

- **Una tarjeta base** (`SelectableCard`): cuatro tarjetas del asistente
  repetían la misma decoración (fondo teñido, canto, borde). Ahora vive una
  sola vez y las demás se apoyan en ella.
- **Modos en dos columnas con paso de página** en vez de una lista que
  scrolea: tarjetas más pequeñas con su ilustración reescalada. Las filas se
  adaptan a la altura (dos donde cabe, una en pantallas muy bajas).
- **El asistente, partido en dos archivos**: la lógica del flujo en
  `chords_setup_screen.dart` (de 1.480 a 421 líneas) y los widgets en
  `chords_setup_widgets.dart` como `part`.
- **El logotipo pasó de un Re a un Fa con cejilla** (el acorde-pared de todo
  principiante), con la cejilla barriendo el mástil al animarse.

**Apunte aparcado — sonido al pulsar el instrumento:** al tocar la tarjeta de
un instrumento sonaría una muestra suya. Es su propia pieza, no de este árbol:
necesita archivos de audio (→ **licencias**, muestras libres de derechos, al
`LICENCIAS.md`) y un paquete de reproducción. Es la cara de "salida" del audio,
hermana pequeña de los árboles 7–10.

**Pendiente de este árbol:** probarlo en un teléfono de verdad, no solo en el
emulador.

---

### Árbol 4 — Persistencia de verdad (BDD)

**Por qué pronto:** estadísticas, puntos débiles, récords y logros necesitan
consultas. Hoy todo son cadenas JSON en `SharedPreferences`. Migrarlo más
tarde, con datos reales dentro, duele mucho más.

**Entra:**
- `drift` sobre `sqlite3`. ⚠️ Comprobar su licencia antes de adoptarlo.
- Esquema alrededor de una tabla central, **`intento`**: qué se pidió,
  instrumento, modo, cuánto se tardó, si se acertó y cuándo. **Toda la
  Sección D sale de consultas sobre esa tabla.**
- Tablas de canciones, sesiones y ajustes.
- Migración sin pérdida de las canciones guardadas hoy en JSON.
- Repositorios detrás de una interfaz, para poder probar sin base de datos.

**No entra:** nube, cuentas, sincronización.

---

### Árbol 5 — Arquitectura de ejercicios

**Por qué pronto:** hay 13 modos en el plan. Hoy son un `enum` de tres valores
y un `switch` dentro de una pantalla. Eso no llega ni a la mitad.

**Entra:**
- `Reto`: qué se le pide al usuario.
- `GeneradorDeRetos`: de dónde salen y en qué orden.
- `Juez`: si la respuesta vale y con qué calidad.
- `FuenteDeRespuesta`: **la pieza clave de todo el proyecto.** Hoy es un
  botón; mañana será el micrófono. Si los modos hablan con esta abstracción y
  no con un botón, el día que llegue la detección **no hay que reescribir ni
  un modo**. Es lo que convierte los árboles 8, 9 y 10 en añadir en vez de
  rehacer.
- `SesionDePractica`: orquesta el bucle y escribe `intento`s.
- HUD común reutilizable (racha, marcador, comentarios, efectos).
- Los modos pasan a ser entradas de un registro, no pantallas.

**Prueba de que funciona:** añadir el modo **"A ciegas"** (solo el nombre del
acorde, sin diagrama) tiene que costar un archivo pequeño y nada más.

---

### Árbol 6 — Las cuatro secciones · **hecho**

Navegación a **Inicio · Entrenar · Canciones · Herramientas · Progreso**, con
las dos nuevas vacías pero con su sitio reservado. Barato y deja el esqueleto
listo. Va después del Árbol 3 para hacerlo ya con forma de móvil.

Sin barra inferior: se probó y se descartó en el Árbol 3 ("sobraba"), y sigue
sin hacer falta — las cinco secciones son accesos en `home_screen.dart`, no
rutas con nombre. El trabajo real era **Canciones**: `LibraryScreen` ya
existía entera (BDD, búsqueda, edición) pero no tenía ningún acceso desde
ningún sitio. Herramientas y Progreso ya tenían su hueco reservado de antes
(afinador real, metrónomo y logros marcados "Pronto"/deshabilitados). Ver
`ESTADO_DISENO.md`.

---

### Árbol 7 — Audio I: captura y afinador · **hecho (fuera de orden)**

Se adelantó a propósito: no tenía sentido construir el resto sobre una función
base que podía no funcionar. **Funciona.** Lo que quedó montado:

- Captura en crudo (`record`, `AndroidAudioSource.unprocessed`) a 16 kHz.
- Filtro de banda de guitarra (paso alto 70 Hz + paso bajo 1 kHz) contra el
  retumbe y el siseo.
- Detección de tono por **método de McLeod (MPM)**, implementación propia
  (`lib/audio/deteccion_tono.dart`), tras comprobar que YIN daba **errores de
  octava** en las cuerdas graves (el 2º armónico tira del periodo al doble). La
  clave: coger el primer pico que llega al 80 % del máximo, no el más alto.
- Estabilidad por mediana de lecturas y confirmación con tiempo mínimo a tono.
- **Afinador dirigido** (mejor que el cromático que se planeó): afinaciones
  (estándar, Drop D, Open G/D, DADGAD), transposición, afinación propia,
  autodetección de cuerda o modo manual, cuerdas afinadas marcadas, y feedback
  con vibración y un "ding" propio.

Queda pendiente del plan original, para cuando haga falta: mover el DSP a un
**isolate** (de momento va en el hilo principal y aguanta), la **calibración de
latencia** (solo para lo rítmico, Árbol 9) y la **pantalla de privacidad** antes
de pedir el micro (antes de publicar).

**El árbol de riesgo, retirado.** Lo que sigue era el plan original:

**Las tres trampas del móvil, por orden de peligro:**

1. **El procesado del micro es el asesino silencioso.** Los teléfonos aplican
   control automático de ganancia, supresión de ruido y cancelación de eco,
   todo afinado para llamadas de voz, y todo **destroza una señal musical**.
   Hay que pedir expresamente la fuente **sin procesar** (en Android existe
   desde la API 24, y no todos los dispositivos la respetan; en iOS es un modo
   concreto de la sesión de audio). Si no se hace, el cromagrama sale basura y
   se pierden semanas culpando al DSP de un problema del sistema operativo.
   **Esto es lo primero que hay que verificar del árbol.**
2. **La latencia de Android es una lotería**: iOS ~10 ms, un Android bueno
   20-40, uno malo más de 100. Solo afecta a los **modos rítmicos**; al
   afinador y a la detección de notas y acordes les da igual.
3. **Batería y calor.** FFT en bucle se nota. Hay que bajar el ritmo de
   análisis cuando no haga falta.

**Entra:**
- Elegir cómo se captura. ⚠️ Comprobar la licencia del paquete antes de
  adoptarlo, igual que con todo lo demás.
- Buffer circular, ventaneado y FFT.
- **Todo el DSP en un isolate aparte.** Si bloquea el hilo de la interfaz, el
  resto se cae como un castillo de naipes.
- Detector monofónico (YIN o autocorrelación) con medida de confianza.
- Pantalla de diagnóstico: onda, espectro, nota, confianza.
- **Calibración de latencia**: tocar 8 veces al clic para medir el desfase.
  Imprescindible para todo lo rítmico.
- **Pantalla de privacidad antes de pedir el micrófono**: el audio se analiza
  en el dispositivo y no se graba ni se envía. Es verdad, es una ventaja
  frente a la competencia y es una declaración formal ante las tiendas.

**Entregable:** **afinador cromático** (Sección C). Es el motor completo
disfrazado de herramienta útil, y es justo lo que uno quiere tener en el móvil.

**Terminado cuando:** afinas la guitarra con el teléfono y acierta; la
latencia está medida y se ve en pantalla.

---

### Árbol 8 — Modos de notas sueltas

Francotirador, Saltos de intervalo, Recorrido de escalas, Habilidad constante.

Los cuatro salen del mismo detector monofónico del Árbol 7: **el árbol con
mejor relación entre lo que cuesta y lo que da.** Incluye el modelo de
escalas, que luego sirve para el diccionario de la Sección C.

---

### Árbol 9 — Audio II: ataques y ritmo

Detección de ataques por flujo espectral. Da de golpe el **metrónomo libre**
(Sección C, con audio programado de verdad, no temporizadores) más Reloj
humano, Eco rítmico, Escalera de BPM y Al ritmo del compás.

Depende por completo de que la calibración del Árbol 7 sea fiable, y es el
único sitio donde la latencia de Android puede dar guerra.

---

### Árbol 10 — Audio III: acordes · **el que da nombre a la app**

La idea que lo hace asumible: **verificamos, no reconocemos.** El entrenador ya
sabe qué acorde ha pedido, así que no hace falta adivinar un acorde cualquiera
(eso es MIR de verdad, muy difícil) sino comprobar que suena EL que toca. Y las
notas exactas que debería sonar las tenemos ya en la base de acordes (la
digitación → qué notas). Es el mismo salto que dimos en el afinador al pasar de
"¿qué nota es?" a "¿estás dando la de esta cuerda?".

**Por qué no sirve el detector del afinador.** El afinador es monofónico: una
nota, un tono. Un acorde es **polifónico**, varias a la vez, y MPM/YIN dan un
solo valor. Separar varias notas a la vez (multi-pitch) es poco fiable. Se
esquiva con el **cromagrama**.

**El método (cromagrama + comparación con el objetivo):**
1. De una ventana corta de audio, una FFT da el espectro; se pliega a **12
   casillas**, una por nota (do, do♯, …), sumando todas las octavas: el
   cromagrama, la "huella" de qué notas suenan sin importar la octava.
2. Del acorde pedido sacamos su huella esperada (sus notas, quizá con más peso
   a la fundamental/bajo).
3. Se comparan (similitud): notas del acorde fuertes y las de fuera flojas →
   correcto. Se confirma manteniéndolo un momento, con el mismo feedback del
   afinador (visto, vibración, "ding").

**Lo que reutilizamos del afinador (Árbol 7):** la captura en crudo, la idea de
"objetivo que ya conocemos", la confirmación con tiempo mínimo y el feedback
sonoro/háptico. Y hace falta por fin lo aplazado: **el DSP en un isolate**, que
una FFT por ventana sí pesa.

**Los retos honestos:**
- **Armónicos.** Los de una nota caen en otras clases (la 3ª suena una quinta
  por encima) y ensucian el cromagrama. Puede pedir "blanqueado" armónico o
  tolerarse con el umbral.
- **Acordes que comparten notas**: C, Cmaj7 y Am7 se parecen; hay que decidir la
  manga ancha y pesar la fundamental para distinguirlos.
- **Ataque, timbre** (acústica vs eléctrica), afinación, cejilla y voicings
  distintos del mismo acorde.
- **CPU/batería**: FFT en bucle → isolate y bajar el ritmo de análisis.

**Fases, árbol a árbol:**
1. **Cromagrama**: FFT (¿propia, o el paquete `fftea`, MIT?) → 12 casillas.
   Tests con señales sintéticas (una nota, un acorde) contra su huella esperada.
2. **Puntuación** contra el acorde objetivo (de la digitación) + umbral. Tests.
3. **Spike jugable**, como el afinador: una pantalla "toca este acorde" que
   escucha y confirma. Ahí se calibra con guitarra real.
4. **Robustez**: ataque, armónicos, isolate, acordes que se parecen.
5. Enganchar a los modos (Precisión, Muerte súbita, Progresión): pasan de
   confirmar a mano a confirmar por sonido **sin reescribirlos**, gracias al
   Árbol 5.

**Decisiones para cuando empecemos:**
- FFT propia vs paquete `fftea` (MIT); y si los graves fallan, pasar a **CQT**
  (transformada de Q constante), mejor en notas bajas pero más trabajo —el mismo
  motivo por el que el afinador se fue al dominio del tiempo.
- v1 = solo verificación del acorde pedido (recomendado). Reconocimiento abierto
  de acordes, mucho más adelante.
- Qué acordes primero: los **abiertos básicos** (mayores/menores), donde la
  detección es más fiable, antes que cejillas y tensiones.

---

### ◆ Hito: publicar la v1.0 gratis ◆

**Aquí se publica, sin pagos todavía.** Afinador, metrónomo y entrenador de
acordes con detección por audio ya son una app de verdad que alguien querría
descargar.

Publicar antes de monetizar baja mucho el riesgo: llegan usuarios reales,
reseñas y fallos en dispositivos que no tienes, y todo eso antes de haber
montado la fontanería de los pagos.

**Hace falta solo:** política de privacidad, pantalla de licencias
(`showLicensePage()`, media hora), formulario de datos de Google ajustado a la
verdad, cadena del micrófono, y la ficha de la tienda. Lista completa en
[LICENCIAS.md](LICENCIAS.md).

---

### Árbol 11 — Progreso, estadísticas y logros (Sección D)

Todo son consultas sobre la tabla `intento` del Árbol 4: racha e historial,
**puntos débiles** (qué acordes y notas se te atragantan), récords, hitos y
logros.

**La joya:** cerrar el bucle. Que los puntos débiles **sesguen la bolsa
aleatoria** hacia lo que llevas peor. Eso es lo que convierte esto en un
entrenador de verdad en vez de un generador de acordes al azar.

---

### Árbol 12 — Pagos y extras

- Compras integradas en ambas tiendas (⚠️ licencia del paquete, como siempre).
- **Comprobación de permisos**: sin ella los extras se desbloquean solos.
- **Validación de recibos.**
- Bote de propinas como producto consumible. **No** se puede enlazar a Ko-fi o
  PayPal desde dentro de la app.
- Inscripción en los programas de desarrollador pequeño: 15 % de comisión en
  vez de 30 %. Hay que pedirlo, no es automático.

**Qué se desbloquea:** canciones ilimitadas, histórico completo de
estadísticas, instrumentos extra, escalas personalizadas. Lo de pago es
**más**, nunca lo que hace la app usable.

---

### Árbol 13 — Cancionero (Sección A) · opcional

Aparcado a propósito. Cuando apetezca, y **sin API**:

- Estado de aprendizaje: *quiero aprenderla → en proceso → me la sé*.
- Progresión metida a mano **eligiendo de la base de acordes propia**, no como
  texto libre: así lo guardado siempre es tocable por el motor.
- Compás y BPM a mano.
- **Reproductor de progresión**: metrónomo marcando y los diagramas cambiando
  a tiempo. Es el puente entre la Sección A y la B.
- Enlace a Songsterr construyendo una URL de búsqueda de su web. Eso es un
  enlace normal y da el mismo resultado práctico.

---

### Árbol 14 — Más instrumentos

- **Piano por MIDI**: si el teclado tiene USB-MIDI la detección es exacta y
  trivial. Lo que en guitarra es el problema difícil, aquí es leer un puerto.
- **Bajo**: mismo motor monofónico con ventanas más largas para los graves.
- **Batería**: solo ataques, ya resuelto en el Árbol 9.

---

### Árbol 15 — Voz

Cantar una nota es **monofónico**: el mismo motor del afinador. Entrenamiento
auditivo cantado (canta la tónica, canta el intervalo) sale casi gratis.

Fuera: técnica vocal, letras, y separar la voz de una mezcla.

---

### Árbol 16 — Sincronización entre dispositivos (Supabase) · opcional, sin fecha

**Por qué no antes:** el Árbol 4 montó la persistencia local (`drift` sobre
`sqlite3`) a propósito sin nube ni cuentas -es justo lo que pedían las
reglas transversales de este documento-, y eso sigue siendo lo correcto
aunque este árbol algún día entre: **local-first siempre**, nube como
sincronización encima, nunca como sustituto. Nadie quiere que practicar un
acorde deje de guardar el intento por no tener cobertura.

**Entra, el día que haga falta de verdad** (David usando Acordia en más de
un dispositivo suyo, no antes):
- Supabase como backend de sincronización: Postgres + Auth.
- Cuentas de usuario (login), que hoy la app no tiene ni necesita.
- Estrategia de conflicto cuando el mismo dato cambia en dos sitios sin red
  entre medias (el caso real: canciones y afinaciones mías, editadas en el
  móvil y en otro dispositivo).
- Política de privacidad actualizada: hoy dice "nada sale del dispositivo"
  (Árbol 7) y con cuentas hay que ser exactos sobre qué sí sube y por qué.
- ⚠️ Licencia y condiciones de Supabase, y coste a la escala de la app, antes
  de adoptarlo -la misma regla que con cualquier dependencia o servicio,
  ver [LICENCIAS.md](LICENCIAS.md).

**No entra:** sustituir `drift` por Supabase. La BDD local sigue siendo la
fuente de verdad en el dispositivo; Supabase sincroniza, no reemplaza.

---

## 6. Reglas transversales

No son árboles: las cumple **cada** árbol.

### Licencias
**Ninguna dependencia entra sin comprobar su licencia y anotarla en
[LICENCIAS.md](LICENCIAS.md).** Es mucho más barato mirarlo antes que
arrancarlo después. Ya hay cuatro paquetes marcados con ⚠️ pendientes de
comprobar en los árboles 4, 7 y 12.

### Datos
Todo lo que genera el usuario va a la BDD, nunca a `SharedPreferences` (que
queda para ajustes sueltos). Cada cambio de esquema lleva su migración: nunca
se pierden datos del usuario.

### Rendimiento
Requisito de cada árbol, no una fase final:
- **El DSP nunca en el hilo de la interfaz.** Isolate, siempre.
- 60 fps durante la práctica, con las partículas corriendo.
- Vigilar el fondo animado cuando haya audio en marcha, y apagarlo si estorba.
- Batería y calor: bajar el ritmo de análisis cuando no haga falta.
- Listas largas siempre perezosas. Arranque por debajo de 2 segundos.

### Privacidad
- **El audio no se graba ni se envía a ninguna parte.** Se analiza en memoria
  y se tira. Es una promesa del producto y una declaración ante las tiendas:
  mantenerla cierta.
- Nada personal en peticiones externas. Las rutas de archivos del usuario no
  se escriben en logs.
- Sin SDKs de publicidad: obligarían a pedir consentimiento de seguimiento,
  complicarían el formulario de datos y van contra el motivo por el que nació
  el proyecto.

### Tests
Teoría, modelos y repositorios cubiertos siempre. Cada modo nuevo, al menos
una prueba de que su juez puntúa bien. El DSP se prueba con señales
generadas: un seno de 440 Hz tiene que dar La.

---

## 7. Fuera del plan

Reconocimiento automático de acordes de una canción grabada, multijugador,
suscripciones y anuncios.

No está descartado todo para siempre, pero nada de esto condiciona ninguna
decisión de los árboles de arriba.

Nube, sincronización y cuentas de usuario **ya no están aquí**: tienen su
propio árbol (16), opcional y sin fecha, el día que David use Acordia en
más de un dispositivo a la vez.
