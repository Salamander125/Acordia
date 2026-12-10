# Acordia

Entrenador de acordes para guitarra y piano, hecho en Flutter.

La idea de fondo: **que la app te escuche**. Que no tengas que decirle "ya está,
lo he tocado" — que lo oiga por el micrófono y te diga si lo has clavado o no.
Eso todavía no existe; lo que hay construido es todo lo que tiene que estar
debajo para que funcione.

## Qué hace hoy

- **Base de acordes** de guitarra y piano: posiciones, digitaciones y cejillas.
- **Diagramas propios** de mástil y teclado, dibujados a medida.
- **Teoría**: 12 tónicas × 28 cualidades, agrupadas en 6 familias.
- **Entrenador** con tres modos:
  - *Descubrimiento* — pasa acordes a tu ritmo.
  - *Contrarreloj* — tiempo por acorde, y corre.
  - *Hasta acertar* — no avanza hasta que lo tienes.
- **Reacciones**: racha, partículas, destellos y unos noventa comentarios
  repartidos en quince situaciones distintas.
- **Bloc de canciones**: lo que quieres aprender, con enlaces y notas.

## Cómo se trabaja

Árbol a árbol, no el bosque entero. Un árbol se planta entero o no se planta:
al terminarlo la app sigue arrancando, los tests están en verde y hay algo
nuevo que se puede usar.

- **[docs/PLAN.md](docs/PLAN.md)** — el plan de árboles, en orden.
- **[docs/LICENCIAS.md](docs/LICENCIAS.md)** — licencias y condiciones de uso.
  Ninguna dependencia entra en el proyecto sin pasar antes por ahí.

## Arrancar

```bash
flutter pub get
flutter run          # Windows funciona hoy; Android es el objetivo
flutter test         # 55 tests
```

El objetivo es el **móvil**; el PC se queda como modo de precisión, para
entrar con una interfaz de audio y señal limpia.

## Privacidad

Cuando llegue la detección por audio: **el sonido se analiza en el dispositivo
y no se graba ni se envía a ninguna parte.** Es una promesa, y está pensada
para cumplirse.

## Créditos

- Acordes: [chords-db](https://github.com/tombatossals/chords-db) (MIT).
- Tipografías: Space Grotesk y Plus Jakarta Sans (OFL 1.1).

El detalle completo, en [docs/LICENCIAS.md](docs/LICENCIAS.md).
