# Acordia — Registro de licencias y condiciones de uso

> Auditoría hecha **antes** de empezar a construir, con la app ya pensada para
> publicarse y monetizarse. El objetivo es no llevarse sustos después.
>
> Última revisión: diciembre de 2026. **Las condiciones cambian**: antes de
> publicar, repasar las marcadas con ⚠️.

---

## 1. Veredicto rápido

| | |
|---|---|
| ✅ **Todo el código y los datos que ya usa la app** | Libres para uso comercial |
| ✅ **Las dos tipografías** | OFL 1.1, se pueden empaquetar y vender la app |
| ✅ **La base de acordes (chords-db)** | MIT, permite vender explícitamente |
| ❌ **Deezer** | Prohibido en app comercial sin acuerdo escrito |
| ❌ **Letras (LRCLIB y similares)** | Las letras tienen derechos; una base comunitaria no da licencia |
| ❌ **API privada de Songsterr** | Su propio `robots.txt` prohíbe `/api/` |
| ❌ **MusicBrainz** | Su API en app comercial publicada cuesta **100 $/mes** |
| ⚠️ **iTunes Search** | Solo para promocionar contenido de la tienda, con su distintivo |

**Conclusión práctica:** la app que hay hoy se puede publicar y cobrar sin
tocar nada. Lo que hay que replantear es **de dónde salen los datos de las
canciones**, no el resto.

---

## 2. Código: dependencias

Auditadas las **90 entradas** de `pubspec.lock`, una por una, leyendo el
fichero de licencia de cada paquete.

**No hay ni una sola licencia copyleft que obligue a abrir el código.**

| Licencia | Cuántos | Qué obliga |
|---|---|---|
| BSD-3-Clause | ~55 | Conservar el aviso de copyright |
| MIT | ~20 | Conservar el aviso de copyright |
| Apache-2.0 | 5 | Conservar avisos y el fichero `NOTICE`; declarar cambios si se modifica |
| MPL-2.0 | 1 (`dbus`) | Solo si se **modifica** ese paquete hay que publicar esos ficheros |

Los de Apache-2.0 son `just_audio`, `rxdart`, `material_color_utilities`,
`clock` y `fake_async`.

**Sobre `dbus`:** salta como sospechoso en un análisis automático porque el
texto de la MPL-2.0 *menciona* la AGPL al definir las "licencias
secundarias". No es AGPL. Además entra solo por `file_picker_linux`, así que
**ni siquiera se empaqueta en móvil**. No hay problema, pero conviene saberlo
para no asustarse la próxima vez.

### Audio: captura y detección de tono (Árbol 7) — ✅ ambos BSD-3-Clause

Para la función base (afinador y, más adelante, detección de notas y acordes):

| Paquete | Versión | Licencia | Para qué |
|---|---|---|---|
| `record` | 7.2.0 | BSD-3-Clause | Captura del micro en crudo (PCM16 en streaming). Permite pedir `AndroidAudioSource.unprocessed`, que es justo lo que hace falta para que Android no "limpie" el sonido. |

Leído su fichero de licencia directamente de la caché de pub: BSD-3-Clause, sin
copyleft. Se puede usar, publicar y vender; solo obliga a conservar el aviso de
copyright, que la pantalla de licencias ya recoge.

Con esto queda resuelto el ⚠️ que había pendiente sobre "el paquete de captura
de audio que se elija".

**Detección de tono: implementación propia, sin dependencias.** Al principio se
probó `pitch_detector_dart` (YIN), pero daba errores de octava en las cuerdas
graves. Se sustituyó por una implementación propia del método de McLeod (MPM)
en `lib/audio/deteccion_tono.dart`: código nuestro, sin paquetes de terceros ni
licencias que arrastrar.

**Sonido de "afinada": propio.** El "ding" de confirmación lo generamos nosotros
(`assets/sounds/afinada.wav`, un seno con envolvente). No se adoptó ninguna
muestra de terceros, así que no hay licencia de audio que arrastrar.

### Persistencia (Árbol 4) — ✅ `drift` MIT, `sqlite3_flutter_libs` MIT

| Paquete | Versión | Licencia | Para qué |
|---|---|---|---|
| `drift` | 2.36.0 | MIT | Capa de BDD sobre SQLite: tablas tipadas, consultas reactivas (`.watch()`), migraciones. |
| `sqlite3_flutter_libs` | 0.6.0+eol | MIT | Empaqueta el binario nativo de SQLite para Android/Windows. |
| `sqlite3` | 3.9.3 | MIT | Bindings Dart de SQLite, usados internamente por `drift`. |
| `path` | 1.9.1 | BSD-3-Clause | Construir la ruta del fichero de la BDD. Ya era dependencia transitiva; ahora directa. |

Las cuatro permisivas, sin copyleft. Con esto queda resuelto el ⚠️ de `drift`
que tenía el Árbol 4 pendiente de comprobar.

**Nota sobre `sqlite3_flutter_libs` 0.6.0+eol:** el sufijo `+eol` es parte del
número de versión que publica el propio paquete (marca que esa build ya no
recibe soporte de su autor), no una señal de licencia ni de seguridad. Revisar
si hay alternativa mejor soportada antes de publicar la app.

### Audio: validación de acordes (Árbol 10) — ✅ `fftea` Apache-2.0

| Paquete | Versión | Licencia | Para qué |
|---|---|---|---|
| `fftea` | 1.5.0+1 | Apache-2.0 | La FFT del cromagrama. Dart puro, bien probada; no reinventamos la transformada. |

Leído su `LICENSE` de la caché de pub: Apache-2.0, permisiva (como `just_audio`).
Se puede usar, publicar y vender conservando el aviso. El resto de la validación
—cromagrama (`lib/audio/cromagrama.dart`) y validador
(`lib/audio/validador_acorde.dart`)— es código nuestro, sin más dependencias.

**Obligación:** incluir una pantalla de licencias. Flutter la trae hecha con
`showLicensePage()` y recoge automáticamente las de todos los paquetes. Es
media hora de trabajo y cubre casi todo lo de arriba.

---

## 3. Datos y tipografías

### chords-db — ✅ MIT

La base de acordes de guitarra y piano, de David Rubert
(github.com/tombatossals/chords-db). La licencia MIT autoriza expresamente
*"use, copy, modify, merge, publish, distribute, sublicense, and/or **sell**"*.

**Obligación:** conservar el aviso de copyright y el texto de la licencia.
Lo cubre la pantalla de licencias si se añade a mano, porque no es un paquete
de pub y Flutter no la recoge sola.

### Space Grotesk y Plus Jakarta Sans — ✅ OFL 1.1

Ambas con su fichero de licencia ya incluido en `assets/fonts/`. La OFL
permite empaquetarlas en una app, incluso de pago.

**Lo único prohibido:** vender las tipografías por separado. No es el caso.

---

## 4. Servicios externos

### ❌ Deezer — descartado

Sus condiciones para desarrolladores limitan el uso a fines *"privados,
personales y no comerciales"* salvo acuerdo escrito, y el acceso a previos de
30 segundos está igualmente condicionado.

Era la mejor fuente técnica (sin clave, metadatos completos, BPM parcial,
previo de 30 s), pero **no es viable en una app monetizada**. Queda
descartada salvo que algún día se negocie con ellos.

### ❌ Letras (LRCLIB y cualquier otra) — descartado

Que una API sirva letras gratis **no da derecho a mostrarlas**. La letra de
una canción tiene derechos de autor de su editorial. Musixmatch y LyricFind
pagan licencias y cobran por ello.

En una app monetizada, enseñar letras sin licencia es exposición legal real.
**No se incluyen.** Si algún día hace falta, la alternativa segura es que el
usuario escriba sus propias notas.

### ❌ API privada de Songsterr — descartado

El `robots.txt` de songsterr.com incluye `Disallow: /api/`, que es
exactamente el endpoint de búsqueda. Lo dicen ellos: no quieren clientes
automáticos ahí.

**Lo que sí se puede:** construir una URL de búsqueda de su web y abrirla en
el navegador. Eso es un enlace normal y corriente, y da el mismo resultado
práctico: tener la tablatura a mano.

### ❌ MusicBrainz — 100 $/mes, descartado

Esto era lo último que quedaba por aclarar. MusicBrainz lo gestiona la
fundación **MetaBrainz**, y su API tiene niveles de acceso con precio:

| Nivel | Precio | Para quién |
|---|---|---|
| Personal / no comercial | 0 $/mes | Uso personal y trabajos de universidad |
| Sin ánimo de lucro | 0 $/mes | Investigación y autores de software de código abierto |
| Start-up en sigilo | 0 $/mes | Proyectos que **aún no se ofrecen al público** |
| **Bronze** | **100 $/mes** | **Apps móviles populares y start-ups pequeñas con producto público** |
| Silver | 600 $/mes | Empresas medianas |
| Gold | 1.250 $/mes | Más de 20 personas |
| Unicorn | 2.000 $/mes | Casos especiales |

Acordia publicada y monetizada encaja en la descripción del nivel
**Bronze** palabra por palabra: una app móvil con producto público. Son
**1.200 $ al año** por la búsqueda de canciones, que es la función que menos
importa de todo el proyecto. No tiene sentido.

**No hay tramo gratis por facturar poco.** Se buscó expresamente: no publican
ningún umbral de ingresos que libere del pago. Los niveles gratuitos son para
entidades sin ánimo de lucro, investigación y código abierto, no para una app
de pago pequeña.

### Corrección sobre la licencia de los datos

En la primera versión de este documento se escribió que los datos de
MusicBrainz eran CC0 sin más. **Es inexacto**, y en un documento legal eso
importa:

- El **núcleo** de la base de datos es **CC0**, dominio público. Esa parte sí
  se puede usar comercialmente sin pedir permiso a nadie.
- **El resto de la base es CC BY-NC-SA 3.0**, que es **explícitamente no
  comercial**.

Es decir: la vía de "me descargo los volcados y me los sirvo yo" tampoco está
despejada. Solo valdría la porción CC0, y los volcados completos son decenas
de gigas.

Por si acaso: el código del servidor de MusicBrainz es GPLv2. Irrelevante
mientras no se aloje uno propio, pero conviene saberlo.

### Lo que sí se puede hacer gratis

Usar su API **mientras se desarrolla**, antes de publicar: el nivel "start-up
en sigilo" cubre exactamente ese caso. El día que la app entre en la tienda,
haría falta Bronze.

**Requisitos técnicos, si algún día se usa:** no hace falta clave de API, pero
sí **1 petición por segundo** como máximo y una cabecera `User-Agent` con
nombre, versión y una forma de contacto. Ahí va un identificador del proyecto,
**nunca un correo personal**.

### ⚠️ iTunes Search — con matices

Sin clave y sin cuenta, unas 20 llamadas por minuto. El problema son las
condiciones: Apple limita el uso de sus recursos (carátulas, previos) a
**promocionar contenido de la tienda**, y pide que aparezcan junto a su
distintivo.

Usar sus carátulas para decorar tu propia biblioteca personal se sale de ese
marco. Y sus términos actuales no son fáciles de localizar. ⚠️ **Revisar los
términos vigentes de Apple Performance Partners antes de usarlo.**

### ✅ La decisión para la v1

**Sin API de metadatos.**

El usuario escribe título y artista, que es **exactamente como funciona la app
hoy**. Riesgo legal: cero. Trabajo: cero, ya está hecho. Y se pierde bien
poco: rellenar dos campos.

La búsqueda automática queda como mejora futura, y solo con una fuente cuyos
términos permitan uso comercial de forma inequívoca.

---

## 5. Tiendas y monetización

### Las propinas y los pagos van por la tienda

Ni Apple ni Google permiten sacar al usuario a un método de pago externo para
bienes digitales dentro de la app. Las propinas se montan como **producto
consumible** de compra integrada. La excepción de donaciones es para entidades
sin ánimo de lucro, que no es el caso.

Enlazar a Ko-fi o PayPal desde dentro de la app es incumplimiento, sobre todo
en Google Play.

### Comisiones

- **Apple:** 15 % con el App Store Small Business Program, para quien ingrese
  hasta un millón de dólares al año (contando lo que llega al desarrollador,
  no lo que paga el cliente). Hay que inscribirse; no es automático.
- **Google Play:** 15 % sobre el primer millón anual. ⚠️ Confirmar las
  condiciones vigentes al inscribirse.

Para la escala de este proyecto: **se queda el 85 %**.

### Modelo acordado

95 % gratis. Pago único de por vida para desbloquear extras, más un bote de
propinas opcional. **Sin suscripción y sin anuncios.**

Nada de SDKs de publicidad: obligarían a pedir consentimiento de seguimiento,
complicarían el formulario de datos y van contra el motivo por el que nació
el proyecto.

**Nunca de pago:** el afinador, el metrónomo y la práctica básica.

---

## 6. Obligaciones antes de publicar

- [ ] Pantalla de licencias con `showLicensePage()`, más chords-db añadido a mano.
- [ ] Política de privacidad publicada (obligatoria en ambas tiendas).
- [ ] Formulario de seguridad de datos de Google Play, ajustado a la verdad.
- [ ] Cadena de uso del micrófono en iOS explicando para qué se usa.
- [ ] Pantalla propia, antes del permiso, diciendo que **el audio se analiza en
      el dispositivo y no se envía ni se guarda**. Es verdad, es una ventaja
      frente a la competencia, y es una declaración formal ante las tiendas:
      mantenerla cierta.
- [ ] Validación de recibos de compra (sin ella, los extras se desbloquean solos).
- [ ] Inscripción en los programas de desarrollador pequeño de ambas tiendas.

---

## 7. Pendiente de confirmar

- ⚠️ Términos vigentes de Apple Performance Partners para la iTunes Search API.
- ⚠️ Condiciones actuales del programa de comisión reducida de Google Play.
- ⚠️ Condiciones de los volcados de MusicBrainz: se reparten en paquetes CC0
      y no-CC0, pero no está confirmado si sus condiciones difieren de las de
      la API. Solo importa si algún día se replantea la búsqueda.
- ✅ ~~Licencia del paquete de captura de audio~~: resuelto. `record` y
      `pitch_detector_dart`, los dos BSD-3-Clause (ver sección 2).

---

## 8. Regla para el futuro

**Ninguna dependencia ni fuente de datos entra en el proyecto sin comprobar
antes su licencia y sus condiciones de uso comercial**, y sin anotarla aquí.
Es mucho más barato mirarlo antes que arrancarlo después.
