import 'package:flutter_test/flutter_test.dart';
import 'package:acordia/audio/portal_ataque.dart';

void main() {
  group('PortalAtaque', () {
    test('un rasgueo (repunte de volumen) arma el portal', () {
      final p = PortalAtaque();
      expect(p.actualizar(0.005), isFalse); // silencio
      expect(p.actualizar(0.20), isTrue); // ataque
      expect(p.armado, isTrue);
    });

    test('la cola que decae del acorde anterior no rearma', () {
      final p = PortalAtaque();
      // Suena un acorde fuerte y se sostiene.
      p.actualizar(0.25);
      p.actualizar(0.22);
      p.actualizar(0.20);
      // Cambiamos de acorde: desarmamos pero la envolvente sigue alta.
      p.rearmar();
      expect(p.armado, isFalse);
      // La cola decae: no debe armar aunque aún suene.
      expect(p.actualizar(0.15), isFalse);
      expect(p.actualizar(0.10), isFalse);
      expect(p.actualizar(0.06), isFalse);
      // Hasta que se rasguea de nuevo con fuerza.
      expect(p.actualizar(0.22), isTrue);
    });

    test('el ruido de fondo por debajo del piso no arma', () {
      final p = PortalAtaque();
      for (final r in [0.004, 0.008, 0.006, 0.01, 0.007]) {
        expect(p.actualizar(r), isFalse);
      }
    });

    test('reiniciar permite que el primer sonido arme', () {
      final p = PortalAtaque()
        ..actualizar(0.3)
        ..reiniciar();
      expect(p.armado, isFalse);
      expect(p.actualizar(0.05), isTrue); // primer sonido tras reinicio total
    });
  });
}
