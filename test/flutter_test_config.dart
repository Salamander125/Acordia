import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Se aplica a todos los tests de `test/` (convención de Flutter para este
/// fichero). `AppDatabase` (Árbol 4) pide su carpeta con `path_provider` y,
/// la primera vez que abre, mira `SharedPreferences` por si hay algo que
/// migrar: ninguno de los dos canales de plataforma existe en un `test()` a
/// palo seco sin esto, y revientan con "Binding has not yet been
/// initialized" o `MissingPluginException` en vez de con el error que de
/// verdad se está probando.
class _RutaDeTestFalsa extends PathProviderPlatform {
  @override
  Future<String?> getApplicationSupportPath() async =>
      Directory.systemTemp.createTempSync('acordia_test_').path;
}

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  PathProviderPlatform.instance = _RutaDeTestFalsa();
  SharedPreferences.setMockInitialValues({});
  await testMain();
}
