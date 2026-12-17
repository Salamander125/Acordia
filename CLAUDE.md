# Acordia

App de entrenamiento musical en Flutter (guitarra y piano, Android primero).
Filosofía: "árbol a árbol" — ver [docs/PLAN.md](docs/PLAN.md) para el orden y
el porqué de cada uno. Nunca copiar una maqueta o idea entera: coger lo que
sirva y tirar el resto.

## Antes de nada

Según de qué vaya la tarea, lee el estado vivo correspondiente — más barato
que rebobinar una conversación larga:

- Motor, audio, arquitectura, persistencia → [docs/ESTADO_CODIGO.md](docs/ESTADO_CODIGO.md)
- Pantallas, widgets, tema, maquetas → [docs/ESTADO_DISENO.md](docs/ESTADO_DISENO.md)
- Planificar o reordenar árboles → [docs/PLAN.md](docs/PLAN.md)
- Antes de añadir cualquier dependencia o fuente de datos → [docs/LICENCIAS.md](docs/LICENCIAS.md)

Si la tarea toca ambos (código y diseño), lee los dos estados.

## Reglas fijas

- **No compilar APK.** David hace su propio release al móvil. Terminar el
  trabajo en `flutter analyze lib test` + `flutter test`, nunca en un build.
- **Commit y push solo cuando se pida explícitamente.** Nunca por iniciativa
  propia, aunque el trabajo esté verificado.
- Comandos: `flutter analyze lib test | grep "•" | grep -v deprecated_member_use`
  (el deprecation de `material.dart` es conocido y no cuenta) y `flutter test`.
- Comentarios de código y mensajes al usuario, en español de España.

## Al terminar una tarea

Actualiza el `ESTADO_*.md` que corresponda: qué cambió, qué quedó a medio
camino, qué decisión quedó pendiente. Un par de párrafos, no un historial.
