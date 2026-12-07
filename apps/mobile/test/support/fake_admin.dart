import 'package:idp_san_blas/core/network/api_exception.dart';
import 'package:idp_san_blas/features/admin/data/admin_models.dart';
import 'package:idp_san_blas/features/admin/data/admin_repository.dart';

ManagedUser managedUser(
  String id,
  String username, {
  String? displayName,
  String role = 'user',
  String status = 'active',
  bool resetRequested = false,
}) =>
    ManagedUser(
      id: id,
      username: username,
      displayName: displayName ?? username.toUpperCase(),
      avatarKey: 'note_blue',
      role: role,
      status: status,
      resetRequested: resetRequested,
    );

/// Panel de administración en memoria; imita las reglas de la API.
class FakeAdminRepository implements AdminRepository {
  FakeAdminRepository({List<ManagedUser>? users, List<TrashedSong>? trash, List<AuditEntry>? audit})
      : stored = [...?users],
        trashed = [...?trash],
        entries = [...?audit];

  final List<ManagedUser> stored;
  final List<TrashedSong> trashed;
  final List<AuditEntry> entries;
  final calls = <String>[];
  int auditPageSize = 50;

  /// Si se asigna, las acciones sobre cuentas fallan así.
  ApiException? failWith;

  void _check() {
    if (failWith != null) throw failWith!;
  }

  ManagedUser _replace(String id, ManagedUser Function(ManagedUser) change) {
    final i = stored.indexWhere((u) => u.id == id);
    return stored[i] = change(stored[i]);
  }

  ManagedUser _with(
    ManagedUser u, {
    String? role,
    String? status,
    bool? resetRequested,
    DateTime? Function()? resetCodeExpiresAt,
  }) =>
      ManagedUser(
        id: u.id,
        username: u.username,
        displayName: u.displayName,
        avatarKey: u.avatarKey,
        role: role ?? u.role,
        status: status ?? u.status,
        resetRequested: resetRequested ?? u.resetRequested,
        resetCodeExpiresAt:
            resetCodeExpiresAt != null ? resetCodeExpiresAt() : u.resetCodeExpiresAt,
      );

  void _ensureAnotherAdmin(String id) {
    final target = stored.firstWhere((u) => u.id == id);
    if (!target.isAdmin) return;
    if (!stored.any((u) => u.id != id && u.isAdmin && u.status == 'active')) {
      throw const ApiException(
        'ULTIMO_ADMIN',
        'La app debe tener al menos un administrador activo.',
      );
    }
  }

  @override
  Future<List<ManagedUser>> users() async => [
        ...stored.where((u) => u.isPending),
        ...stored.where((u) => !u.isPending),
      ];

  @override
  Future<ManagedUser> setStatus(String id, String status) async {
    calls.add('status:$id:$status');
    _check();
    if (status == 'disabled') _ensureAnotherAdmin(id);
    return _replace(id, (u) => _with(u, status: status));
  }

  @override
  Future<ManagedUser> removeAdmin(String id) async {
    calls.add('demote:$id');
    _check();
    _ensureAnotherAdmin(id);
    return _replace(id, (u) => _with(u, role: 'user'));
  }

  @override
  Future<void> deleteUser(String id) async {
    calls.add('delete:$id');
    _check();
    _ensureAnotherAdmin(id);
    stored.removeWhere((u) => u.id == id);
  }

  @override
  Future<ResetCode> createResetCode(String id) async {
    calls.add('resetCode:$id');
    _check();
    final expires = DateTime(2026, 12, 14, 18, 30);
    _replace(id, (u) => _with(u, resetRequested: false, resetCodeExpiresAt: () => expires));
    return ResetCode('K7P-4QX', expires);
  }

  @override
  Future<void> dismissResetRequest(String id) async {
    calls.add('dismissReset:$id');
    _replace(id, (u) => _with(u, resetRequested: false));
  }

  @override
  Future<List<TrashedSong>> trash() async => [...trashed];

  @override
  Future<void> restoreSong(String id) async {
    calls.add('restore:$id');
    trashed.removeWhere((s) => s.id == id);
  }

  @override
  Future<AuditPage> audit({String? cursor}) async {
    final start = cursor == null ? 0 : entries.indexWhere((e) => e.id == cursor) + 1;
    final page = entries.skip(start).take(auditPageSize).toList();
    final more = start + page.length < entries.length;
    return AuditPage(page, more ? page.last.id : null);
  }
}
