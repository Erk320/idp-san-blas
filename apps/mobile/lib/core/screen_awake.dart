import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Pantalla siempre encendida mientras se toca (modo escenario).
abstract class ScreenAwake {
  Future<void> keepOn(bool on);
}

class WakelockScreenAwake implements ScreenAwake {
  @override
  Future<void> keepOn(bool on) async {
    try {
      await WakelockPlus.toggle(enable: on);
    } catch (_) {
      // Si el teléfono no lo permite, se sigue sin mantenerla encendida.
    }
  }
}

final screenAwakeProvider = Provider<ScreenAwake>((ref) => WakelockScreenAwake());
