# Estado del diseño — pantallas, widgets, tema

Vivo: se actualiza al cerrar cada sesión que toque esto. No es historial, es
la foto de ahora mismo.

## Dónde estamos (17 dic 2026)

- **Tema**: `AppTheme` con `brandGradient`, `InstrumentSkin` por instrumento
  (guitarra ámbar, bajo violeta, piano azul, batería cobre, herramientas
  teal). Cada pantalla se tiñe envolviendo `Scaffold` con `AppBackground` +
  `AnimatedTheme` — nunca al revés, o la `AppBar` sale sin teñir.
- **Selector de instrumento** (`chords_setup_widgets.dart`,
  `_InstrumentCard`): **iconos de Material**, no ilustraciones. Se probó a
  dibujar los cuatro instrumentos a mano en Dart (`CustomPainter`) y David
  los rechazó ("las formas... horribles"); se revirtió por completo, incluida
  la herramienta de vista previa (`tool/vista_previa.dart`, borrada). No
  volver a intentarlo sin pedirlo él explícitamente.
- **Flujo de configuración** (`chords_setup_screen.dart` +
  `_widgets.dart`): sin barra de pasos arriba (ocupaba franja y no decía
  nada que el título + "Atrás" no dijeran ya). El fondo envuelve el
  `Scaffold`, no al revés: antes dejaba una franja negra arriba y abajo del
  flujo que no existe en la pantalla de práctica.
- **Afinaciones** (`tuner_screen.dart`): rediseño completo.
  - Púas (`lib/widgets/pua_afinacion.dart`): la afinación como una púa
    dibujada en Dart, con las notas dentro y las que cambian respecto a la
    estándar marcadas en color. Familias con su propio sello de color
    (`selloFamilia`).
  - Rejilla responsive (`_rejillaPuas`) que calcula columnas para un ancho
    objetivo; las filas incompletas se centran (`WrapAlignment.center`).
  - La hoja (`_AfinacionSheet`) tiene **altura fija** (86% de pantalla) para
    sus tres vistas (rápidas/biblioteca/editor), con un armazón compartido
    (`_armazon`: cabecera + cuerpo con scroll + pie anclado) — antes cada
    vista medía lo que quisiera y la hoja daba saltos al cambiar de vista.
  - Biblioteca con buscador (por nombre y por notas) y filtro por familia
    en chips horizontales.
- **Mascotas de dificultad** (`lib/widgets/mascota_nivel.dart`): 6 niveles,
  pintadas a mano (sí aceptadas, a diferencia de los instrumentos). Cuernos
  grandes y curvados (no bultos), llamas hacia abajo con gradiente,
  chispas como estrellas de 4 puntas, no cruces. Sin corona en el nivel 6:
  cuernos + llamas + corona juntos no se leían.

## Decisiones de estilo que no hay que repetir

- Nunca neón/cian fuera de la paleta de la casa.
- Verificar visualmente lo que se pinta a mano con un render real
  (`flutter test` + `RenderRepaintBoundary.toImage()` a un PNG), no "a ojo"
  leyendo el código del `CustomPainter`.
- Simetría: toda fila o rejilla incompleta se centra, nunca se queda pegada
  a un lado.

- **Árbol 6 (las cuatro secciones)**: hecho esta sesión, sin barra inferior
  (se probó y se descartó antes, en el Árbol 3: "sobraba"). Las secciones
  siguen siendo accesos en `home_screen.dart`, no rutas con nombre:
  - **Canciones** era el agujero real — `LibraryScreen` ya existía (con
    búsqueda, edición, BDD) pero no tenía ningún acceso desde ningún sitio.
    Ahora hay una `_ActionCard` ("Tus canciones") entre el héroe y
    Herramientas.
  - **Herramientas** y **Progreso** ya tenían su sitio reservado de antes
    (afinador real, metrónomo y logros marcados "Pronto"/deshabilitados):
    no hizo falta tocarlos.
  - Test nuevo en `widget_test.dart` que abre la biblioteca desde el acceso
    y comprueba que se puede volver. El test viejo que esperaba que
    "Canciones" **no** apareciera se actualizó: ya aparece, a propósito.

## Pendiente

- El modo "A ciegas" (ver `ESTADO_CODIGO.md`) no tiene tarjeta en el
  asistente — decidir si entra y con qué ilustración/color.
- Sonido al pulsar la tarjeta de instrumento: apuntado en el plan, no hecho
  (necesita muestras de audio con licencia, ver `LICENCIAS.md`).
- Canciones no tiene color de instrumento reservado (la sección A nunca lo
  tuvo en el plan): su tarjeta usa el gris neutro de `_ActionCard` sin
  degradado. Decidir si le hace falta uno el día que la sección crezca.

## Siguiente candidato natural

Ninguno abierto ahora mismo en diseño puro. El árbol 11 (progreso) es quien
le daría contenido real a la tarjeta de "Tus logros", hoy deshabilitada.
