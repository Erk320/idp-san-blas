import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/realtime/realtime_controller.dart';
import '../auth/auth_controller.dart';
import '../comments/comments_providers.dart';
import 'data/announcement.dart';

/// Además de los avisos en vivo, el conteo se consulta cada minuto (PLAN §7).
const unreadPollInterval = Duration(seconds: 60);

/// Falso en las pruebas: la animación infinita del pulso no deja "asentarse" la pantalla.
final pulseAnimationsProvider = Provider<bool>((ref) => true);

/// Comunicados sin leer → el ícono de Comunicados pulsa y muestra el número.
final unreadCountProvider =
    AsyncNotifierProvider<UnreadCountController, int>(UnreadCountController.new);

class UnreadCountController extends AsyncNotifier<int> {
  @override
  Future<int> build() async {
    final userId = ref.watch(currentUserProvider.select((u) => u?.id));
    if (userId == null) return 0;
    final sub = ref.watch(realtimeProvider.notifier).events.listen((event) {
      if (event.type == 'ready' || event.type == 'announcement') refresh();
    });
    final timer = Timer.periodic(unreadPollInterval, (_) => refresh());
    ref.onDispose(() {
      sub.cancel();
      timer.cancel();
    });
    return ref.read(communicationRepositoryProvider).unreadCount();
  }

  Future<void> refresh() async {
    try {
      state = AsyncData(await ref.read(communicationRepositoryProvider).unreadCount());
    } on ApiException {
      // Se reintenta en el siguiente ciclo.
    }
  }
}

final announcementsProvider = AsyncNotifierProvider.autoDispose<AnnouncementsController,
    List<Announcement>>(AnnouncementsController.new);

class AnnouncementsController extends AutoDisposeAsyncNotifier<List<Announcement>> {
  @override
  Future<List<Announcement>> build() async {
    final sub = ref.watch(realtimeProvider.notifier).events.listen((event) {
      if (event.type == 'ready' || event.type == 'announcement') refresh();
    });
    ref.onDispose(sub.cancel);
    return ref.read(communicationRepositoryProvider).announcements();
  }

  Future<void> refresh() async {
    try {
      state = AsyncData(await ref.read(communicationRepositoryProvider).announcements());
    } on ApiException catch (e, st) {
      if (!state.hasValue) state = AsyncError(e, st);
    }
  }

  /// Marca como leído (primero en pantalla, luego en la API).
  Future<void> markRead(String id) async {
    final list = state.valueOrNull;
    final item = list?.where((a) => a.id == id).firstOrNull;
    if (list == null || item == null || item.read) return;
    state = AsyncData([for (final a in list) a.id == id ? a.copyWith(read: true) : a]);
    try {
      await ref.read(communicationRepositoryProvider).markRead(id);
    } on ApiException {
      // Si falla, quedará como no leído en la próxima recarga.
    }
    await ref.read(unreadCountProvider.notifier).refresh();
  }

  Future<void> markAllRead() async {
    for (final a in [...?state.valueOrNull]) {
      if (!a.read) await markRead(a.id);
    }
  }

  Future<void> publish(String title, String body, {required bool pinned}) async {
    final created = await ref
        .read(communicationRepositoryProvider)
        .createAnnouncement(title, body, pinned: pinned);
    final list = state.valueOrNull ?? const [];
    state = AsyncData([created, for (final a in list) if (a.id != created.id) a]);
    await refresh();
  }
}
