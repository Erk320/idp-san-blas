/// Usuario autenticado tal como lo devuelve la API (nunca incluye la contraseña).
class AppUser {
  const AppUser({
    required this.id,
    required this.username,
    required this.displayName,
    required this.avatarKey,
    required this.role,
    this.status = 'active',
    this.mustChangeMasterPassword = false,
  });

  final String id;
  final String username;
  final String displayName;
  final String avatarKey;
  final String role;

  /// `active`, `pending` (espera aprobación de un admin) o `disabled`.
  final String status;

  /// Solo admins: la Master Password inicial aún no se ha cambiado.
  final bool mustChangeMasterPassword;

  bool get isAdmin => role == 'admin';
  bool get isPending => status == 'pending';

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'] as String,
        username: json['username'] as String,
        displayName: json['displayName'] as String,
        avatarKey: json['avatarKey'] as String,
        role: json['role'] as String,
        status: json['status'] as String? ?? 'active',
        mustChangeMasterPassword: json['mustChangeMasterPassword'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'displayName': displayName,
        'avatarKey': avatarKey,
        'role': role,
        'status': status,
        'mustChangeMasterPassword': mustChangeMasterPassword,
      };

  AppUser copyWith({
    String? username,
    String? displayName,
    String? avatarKey,
    String? role,
    String? status,
    bool? mustChangeMasterPassword,
  }) =>
      AppUser(
        id: id,
        username: username ?? this.username,
        displayName: displayName ?? this.displayName,
        avatarKey: avatarKey ?? this.avatarKey,
        role: role ?? this.role,
        status: status ?? this.status,
        mustChangeMasterPassword: mustChangeMasterPassword ?? this.mustChangeMasterPassword,
      );
}
