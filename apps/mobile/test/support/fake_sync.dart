import 'package:idp_san_blas/core/network/api_exception.dart';
import 'package:idp_san_blas/core/sync/sync_repository.dart';
import 'package:idp_san_blas/core/sync/team_data.dart';

import 'fakes.dart';

/// `GET /sync` simulado: siempre envía todo lo que tienen los repositorios falsos.
class FakeSyncRepository implements SyncRepository {
  FakeSyncRepository(this.songs, this.planning);

  final FakeSongsRepository songs;
  final FakePlanningRepository planning;
  var calls = 0;
  var _clock = DateTime.utc(2026, 12, 10, 12);

  /// Sin señal: falla como Dio sin conexión.
  bool offline = false;

  @override
  Future<SyncResult> sync({DateTime? since}) async {
    calls++;
    if (offline) {
      throw const ApiException(ApiException.sinConexion, 'No se pudo conectar con el servidor.');
    }
    if (songs.failWith != null) throw songs.failWith!;
    if (planning.failWith != null) throw planning.failWith!;
    final snap = planning.snapshot();
    _clock = _clock.add(const Duration(minutes: 1));
    return SyncResult(
      serverTime: _clock,
      full: true,
      songs: [...songs.songs],
      setlists: snap.setlists,
      events: snap.events,
    );
  }
}
