# Estado del código — motor, audio, arquitectura

Vivo: se actualiza al cerrar cada sesión que toque esto. No es historial, es
la foto de ahora mismo.

## Dónde estamos (17 dic 2026)

- **Árbol 7 (captura + afinador)**: hecho. `lib/audio/captura_audio.dart`,
  `deteccion_tono.dart` (McLeod/MPM propio). Afinador dirigido en
  `tuner_screen.dart`, con afinaciones curadas y editor propio.
- **Árbol 10 (detección de acordes)**: hecho, fuera de orden. Pipeline:
  `captura_audio` → `cromagrama.dart` (FFT vía `fftea`) →
  `suavizador_croma.dart` (media de 3 ventanas) → `validador_acorde.dart`
  (coseno contra plantilla armónica de 8 parciales, rival-margin) →
  `detector_acordes.dart` (ventana deslizante + `portal_ataque.dart`,
  exige un rasgueo nuevo). Probado con un banco sintético
  (`test/banco_deteccion_test.dart`, `sintetizador_guitarra.dart`).
- **Árbol 5 (arquitectura de ejercicios)**: hecho esta sesión. Antes todo
  vivía cableado a mano en `chord_practice_screen.dart` (850 líneas,
  `setState` por todas partes). Ahora:
  - `lib/services/juez.dart` — `Juez`/`Veredicto`: si vale y con qué calidad.
  - `lib/services/generador_retos.dart` — `GeneradorDeRetos`: de dónde sale
    cada reto (hoy al azar, distinto del actual).
  - `lib/audio/fuente_respuesta.dart` — `FuenteDeRespuesta`: la abstracción
    clave. `DetectorAcordes` la implementa (micro); `FuenteManual`
    (`lib/audio/fuente_manual.dart`) es el no-op para descubrimiento o sin
    permiso de micro.
  - `lib/services/sesion_practica.dart` — `SesionDePractica extends
    ChangeNotifier`: orquesta todo. La pantalla es una vista tonta que
    escucha con `ListenableBuilder`, sin un solo `setState` propio.
  - Prueba de que compensa: modo **"A ciegas"** añadido en
    `PracticeMode` + un método de 15 líneas en la pantalla. No tiene
    tarjeta en el asistente de configuración todavía (eso es trabajo
    visual aparte, no se ha hecho).
  - **No se usa Riverpod.** El resto de la app es `StatefulWidget` +
    `setState` + servicios planos; meterlo solo aquí habría fragmentado el
    manejo de estado. `ChangeNotifier` es la pieza más ligera que encaja.
- **Árbol 4 (persistencia, BDD con `drift`)**: hecho esta sesión.
  `lib/data/db/app_database.dart` (`AppDatabase`, instancia única perezosa en
  `AppDatabase.instance`), sobre `NativeDatabase` sin isolate aparte (tablas
  pequeñas, un uso personal; con isolate aparte daba tiempos de respuesta
  irregulares en los tests de widgets). Tablas `STRICT` con `CHECK`:
  `canciones`, `afinaciones_mias`, `acceso_rapido` e **`intentos`** (la
  central del plan: acorde, instrumento, modo, acertado, calidad, duración,
  instante UTC). DAOs en `lib/data/daos/` -única puerta a `package:drift`-,
  devuelven siempre objetos de valor (`Song`, `Afinacion`, `Intento`), nunca
  una fila de drift.
  - `SongRepository` y `AfinacionRepository` mantienen su API de siempre
    (`load`, `add`, `guardarMia`, `rapidas`...) pero ahora llaman a su DAO en
    vez de a `SharedPreferences`. Ningún widget cambió.
  - **Migración sin pérdida**: al crear la BDD (`MigrationStrategy.onCreate`,
    una sola vez), `AppDatabase` lee las claves viejas de
    `SharedPreferences` (`musicguide_songs_v1`,
    `acordia_afinaciones_custom_v1`, `acordia_afinaciones_rapidas_v1`) y las
    vuelca en las tablas nuevas. Las claves viejas se dejan tal cual, por si
    algo fallara a medias.
  - `SesionDePractica` ya escribe `intento`s: un `registrar` opcional
    (`void Function(Intento)?`) que la pantalla de práctica conecta a
    `IntentoRepository().registrar` (fire-and-forget, no bloquea el bucle de
    juego); en los tests se deja `null` y no toca la BDD. El modo
    descubrimiento no registra nada: no tiene veredicto.
  - **Tests**: ya no usan `SharedPreferences.setMockInitialValues` para la
    BDD -eso migró, no es el almacén de verdad-; los de `AfinacionRepository`
    (`test/afinacion_test.dart`) usan una `AppDatabase(NativeDatabase.memory())`
    nueva por test, aislada. Hizo falta `test/flutter_test_config.dart`
    (aplica a todo `test/`): inicializa el binding de Flutter, simula
    `path_provider` con un directorio temporal y resetea `SharedPreferences`
    a vacío -sin esto, la migración interna revienta con "Binding has not
    yet been initialized" en un `test()` a palo seco.
  - Licencias anotadas en `LICENCIAS.md`: `drift`, `sqlite3_flutter_libs`,
    `sqlite3`, `path`, las cuatro MIT/BSD-3, sin copyleft.
  - **No entró** (fuera del árbol a propósito): streams reactivos (`.watch()`)
    -los repositorios siguen siendo `load()` imperativo, de sobra para el
    volumen de un entrenador personal-, nube, cuentas, sincronización.

## Tests

`test/generador_retos_test.dart`, `juez_test.dart`, `sesion_practica_test.dart`
(headless, con una `FuenteFalsa implements FuenteDeRespuesta`, sin pumpear
ningún widget). 211 tests en verde en total a fecha de hoy.

## Pendiente de este árbol (7 y 5)

- Probarlo en un teléfono real, no solo en el emulador.
- Decidir si "A ciegas" entra en el asistente de configuración (eso ya es
  Diseño: ver `ESTADO_DISENO.md`).

## Pendiente del Árbol 4

- No hay ninguna pantalla que lea la tabla `intento` todavía (eso es el
  Árbol 11: progreso, puntos débiles, récords). Hoy se escribe pero no se
  consulta.
- `sqlite3_flutter_libs` quedó anotado en `LICENCIAS.md` como `0.6.0+eol`
  (sin soporte de su autor, no un problema de licencia): revisar alternativa
  antes de publicar.

## Siguiente candidato natural

Árbol 11 (progreso) es quien le da sentido a la tabla `intento` que ya se
está rellenando; o Árbol 6 (las cuatro secciones), si se prefiere primero el
hueco de navegación.
