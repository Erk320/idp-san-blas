/// Usuario autenticado tal como lo devuelve la API (nunca incluye la contraseña).
class AppUser {
  const AppUser({
    required this.id,
    required this.username,
    required this.displayName,
    required this.avatarKey,
    required this.role,
    this.mustChangeMasterPassword = false,
  });

  final String id;
  final String username;
  final String displayName;
  final String avatarKey;
  final String role;

  /// Solo admins: la Master Password inicial aún no se ha cambiado.
  final bool mustChangeMasterPassword;

  bool get isAdmin => role == 'admin';

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'] as String,
        username: json['username'] as String,
        displayName: json['displayName'] as String,
        avatarKey: json['avatarKey'] as String,
        role: json['role'] as String,
        mustChangeMasterPassword: json['mustChangeMasterPassword'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'displayName': displayName,
        'avatarKey': avatarKey,
        'role': role,
        'mustChangeMasterPassword': mustChangeMasterPassword,
      };

  AppUser copyWith({
    String? username,
    String? displayName,
    String? avatarKey,
    String? role,
    bool? mustChangeMasterPassword,
  }) =>
      AppUser(
        id: id,
        username: username ?? this.username,
        displayName: displayName ?? this.displayName,
        avatarKey: avatarKey ?? this.avatarKey,
        role: role ?? this.role,
        mustChangeMasterPassword: mustChangeMasterPassword ?? this.mustChangeMasterPassword,
      );
}
