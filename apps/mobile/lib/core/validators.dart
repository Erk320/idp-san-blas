/// Validaciones de formularios; mismas reglas que la API.
final RegExp _usernamePattern = RegExp(r'^[a-z0-9._]{3,30}$');

String normalizeUsername(String value) => value.trim().toLowerCase();

String? validateUsername(String? value) {
  final v = normalizeUsername(value ?? '');
  if (v.isEmpty) return 'Escribe tu ID.';
  if (!_usernamePattern.hasMatch(v)) {
    return 'De 3 a 30 caracteres: letras, números, punto o guion bajo (sin espacios ni tildes).';
  }
  return null;
}

String? validateDisplayName(String? value) {
  final v = (value ?? '').trim();
  if (v.isEmpty) return 'Escribe tu nombre.';
  if (v.length > 60) return 'Máximo 60 caracteres.';
  return null;
}

String? validateNewPassword(String? value) {
  final v = value ?? '';
  if (v.length < 8) return 'Mínimo 8 caracteres.';
  if (v.length > 128) return 'Máximo 128 caracteres.';
  return null;
}

String? validateRequired(String? value, String message) =>
    (value ?? '').isEmpty ? message : null;

String? Function(String?) validateMatches(String Function() other) =>
    (value) => value == other() ? null : 'Las contraseñas no coinciden.';
