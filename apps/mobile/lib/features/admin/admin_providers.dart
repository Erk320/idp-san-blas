import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/realtime/realtime_controller.dart';
import '../auth/auth_controller.dart';
import '../songs/songs_providers.dart';
import 'data/admin_models.dart';
import 'data/admin_repository.dart';

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => HttpAdminRepository(ref.watch(dioProvider)),
);

/// Usuarios (pendientes primero). Se recarga en vivo con altas y cambios de cuentas.
final adminUsersProvider =
    AsyncNotifierProvider.autoDispose<AdminUsersController, List<ManagedUser>>(
  AdminUsersController.new,
);

class AdminUsersController extends AutoDisposeAsyncNotifier<List<ManagedUser>> {
  AdminRepository get _repo => ref.read(adminRepositoryProvider);

  @override
  Future<List<ManagedUser>> build() async {
    final isAdmin = ref.watch(currentUserProvider.select((u) => u?.isAdmin ?? false));
    if (!isAdmin) return const [];
    final sub = ref.watch(realtimeProvider.notifier).events.listen((e) {
      if (e.type == 'users' || e.type == 'ready') refresh();
    });
    ref.onDispose(sub.cancel);
    return _repo.users();
  }

  Future<void> refresh() async {
    try {
      state = AsyncData(await _repo.users());
    } on ApiException {
      // Se reintenta con el próximo aviso.
    }
  }

  Future<void> approve(ManagedUser u) => _run(() => _repo.setStatus(u.id, 'active'));
  Future<void> disable(ManagedUser u) => _run(() => _repo.setStatus(u.id, 'disabled'));
  Future<void> enable(ManagedUser u) => _run(() => _repo.setStatus(u.id, 'active'));
  Future<void> removeAdmin(ManagedUser u) => _run(() => _repo.removeAdmin(u.id));

  /// Rechazar una cuenta pendiente también la elimina.
  Future<void> delete(ManagedUser u) => _run(() => _repo.deleteUser(u.id));

  Future<void> _run(Future<Object?> Function() action) async {
    await action();
    await refresh();
  }
}

/// Cuentas esperando aprobación (para el aviso en Perfil y en el panel).
final pendingUsersCountProvider = Provider.autoDispose<int>(
  (ref) => ref.watch(adminUsersProvider).valueOrNull?.where((u) => u.isPending).length ?? 0,
);

final trashProvider = FutureProvider.autoDispose<List<TrashedSong>>(
  (ref) => ref.watch(adminRepositoryProvider).trash(),
);

/// Restaura y recarga la papelera y la biblioteca.
Future<void> restoreSong(WidgetRef ref, TrashedSong song) async {
  await ref.read(adminRepositoryProvider).restoreSong(song.id);
  ref.invalidate(trashProvider);
  invalidateSongs(ref);
}

class AuditState {
  const AuditState(this.items, this.nextCursor, {this.loadingMore = false});
  final List<AuditEntry> items;
  final String? nextCursor;
  final bool loadingMore;
}

final auditProvider = AsyncNotifierProvider.autoDispose<AuditController, AuditState>(
  AuditController.new,
);

class AuditController extends AutoDisposeAsyncNotifier<AuditState> {
  @override
  Future<AuditState> build() async {
    final page = await ref.read(adminRepositoryProvider).audit();
    return AuditState(page.items, page.nextCursor);
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || current.nextCursor == null || current.loadingMore) return;
    state = AsyncData(AuditState(current.items, current.nextCursor, loadingMore: true));
    try {
      final page = await ref.read(adminRepositoryProvider).audit(cursor: current.nextCursor);
      state = AsyncData(AuditState([...current.items, ...page.items], page.nextCursor));
    } on ApiException {
      state = AsyncData(current);
      rethrow;
    }
  }
}
