import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/auth_controller.dart';
import '../providers.dart';
import 'realtime_source.dart';
import 'sse.dart';

enum RealtimeStatus { offline, connecting, connected }

final realtimeSourceProvider = Provider<RealtimeSource>(
  (ref) => HttpRealtimeSource(ref.watch(dioProvider)),
);

/// Espera antes del reintento número [attempt] (0, 1, 2…): 1 s, 2 s, 4 s… hasta 30 s.
Duration reconnectDelay(int attempt) => Duration(seconds: min(30, 1 << min(attempt, 5)));

/// Conexión en vivo mientras hay sesión, con reconexión exponencial.
/// Los demás providers escuchan [events]; el estado dice si hay que hacer polling.
final realtimeProvider =
    NotifierProvider<RealtimeController, RealtimeStatus>(RealtimeController.new);

class RealtimeController extends Notifier<RealtimeStatus> {
  final _events = StreamController<RealtimeEvent>.broadcast();
  StreamSubscription<RealtimeEvent>? _sub;
  Timer? _retry;
  var _attempt = 0;

  /// `ready` (cada vez que conecta, para recargar lo perdido), `comment` y `announcement`.
  Stream<RealtimeEvent> get events => _events.stream;

  @override
  RealtimeStatus build() {
    final signedIn = ref.watch(currentUserProvider.select((u) => u?.id)) != null;
    ref.onDispose(_stop);
    if (!signedIn) return RealtimeStatus.offline;
    // Al volver la app a primer plano no se espera el resto del reintento.
    final lifecycle = AppLifecycleListener(onResume: reconnectNow);
    ref.onDispose(lifecycle.dispose);
    Future.microtask(_connect);
    return RealtimeStatus.connecting;
  }

  /// Reintenta ya (p. ej. al volver la app a primer plano).
  void reconnectNow() {
    if (state != RealtimeStatus.offline || _retry == null) return;
    _retry?.cancel();
    _retry = null;
    _connect();
  }

  void _connect() {
    if (_sub != null) return;
    state = RealtimeStatus.connecting;
    _sub = ref.read(realtimeSourceProvider).connect().listen(
      (event) {
        if (event.type == 'ping') return;
        // Cambió la propia cuenta (aprobada, deshabilitada, sin rol admin…): revalidarla.
        if (event.type == 'session') {
          ref.read(authControllerProvider.notifier).revalidate();
        }
        if (event.type == 'ready') {
          _attempt = 0;
          state = RealtimeStatus.connected;
        }
        _events.add(event);
      },
      onError: (Object _) => _dropped(),
      onDone: _dropped,
      cancelOnError: true,
    );
  }

  void _dropped() {
    _sub = null;
    state = RealtimeStatus.offline;
    _retry = Timer(reconnectDelay(_attempt++), () {
      _retry = null;
      _connect();
    });
  }

  void _stop() {
    _sub?.cancel();
    _sub = null;
    _retry?.cancel();
    _retry = null;
    _attempt = 0;
  }
}
