import 'package:flutter/material.dart';

import '../models/practice.dart';
import '../services/chord_service.dart';
import 'guitar_chord_diagram.dart';
import 'piano_chord_diagram.dart';

/// Muestra un acorde resuelto para un instrumento: nombre, diagrama (guitarra o
/// piano) de la posición indicada, navegación entre posiciones (opcional) y las
/// notas. Se reutiliza en los distintos modos de práctica.
class ChordView extends StatelessWidget {
  const ChordView({
    super.key,
    required this.resolved,
    required this.instrument,
    this.position = 0,
    this.onPosition,
    this.showName = true,
    this.showNotes = true,
    this.etiqueta,
  });

  final ResolvedChord resolved;
  final PracticeInstrument instrument;
  final int position;

  /// Matiz que desambigua la forma ("cejilla", "traste 5"), bajo el nombre.
  final String? etiqueta;

  /// Si no es `null` y hay más de una posición, muestra flechas para cambiarla.
  final ValueChanged<int>? onPosition;
  final bool showName;
  final bool showNotes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isGuitar = instrument.isGuitar;
    final count =
        isGuitar ? resolved.guitarVoicings.length : resolved.pianoVoicings.length;
    final safePos = count == 0 ? 0 : position.clamp(0, count - 1);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showName) ...[
          Text(
            resolved.name,
            style: theme.textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: scheme.primary,
              letterSpacing: -1,
            ),
          ),
          Text(
            resolved.fullLabel,
            style: theme.textTheme.titleMedium
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
          if (etiqueta != null) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                etiqueta!,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
        ],
        _diagram(context, isGuitar, count, safePos),
        if (onPosition != null && count > 1) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: safePos > 0 ? () => onPosition!(safePos - 1) : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Text('Posición ${safePos + 1} de $count'),
              IconButton(
                onPressed: safePos < count - 1
                    ? () => onPosition!(safePos + 1)
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ],
        if (showNotes) ...[
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final note in resolved.noteNames)
                Chip(
                  label: Text(note,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  backgroundColor: scheme.secondaryContainer,
                  side: BorderSide.none,
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _diagram(BuildContext context, bool isGuitar, int count, int pos) {
    if (count == 0) {
      final other = isGuitar ? 'piano' : 'guitarra';
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(
          'Sin posiciones para este acorde en este instrumento.\nPrueba con $other.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      );
    }
    if (isGuitar) {
      return GuitarChordDiagram(
        voicing: resolved.guitarVoicings[pos],
        width: 230,
      );
    }
    return LayoutBuilder(
      builder: (context, c) => PianoChordDiagram(
        voicing: resolved.pianoVoicings[pos],
        width: c.maxWidth.clamp(0, 380).toDouble(),
        height: 120,
      ),
    );
  }
}
