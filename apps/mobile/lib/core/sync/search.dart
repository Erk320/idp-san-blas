/// Búsqueda en el teléfono, igual que la de la API (`search-text.ts`): sin tildes ni
/// mayúsculas, y la letra sin acordes ni directivas, así "corazon" encuentra `cora[C]zón`.
library;

const _accents = {
  'á': 'a', 'à': 'a', 'ä': 'a', 'â': 'a', 'ã': 'a', 'å': 'a',
  'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e',
  'í': 'i', 'ì': 'i', 'ï': 'i', 'î': 'i',
  'ó': 'o', 'ò': 'o', 'ö': 'o', 'ô': 'o', 'õ': 'o',
  'ú': 'u', 'ù': 'u', 'ü': 'u', 'û': 'u',
  'ñ': 'n', 'ç': 'c',
};

final _accentPattern = RegExp('[${_accents.keys.join()}]');

String normalizeForSearch(String text) => text
    .toLowerCase()
    .replaceAllMapped(_accentPattern, (m) => _accents[m[0]]!)
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

String buildSearchText(String title, String? author, String content) {
  final lyrics = content
      .split(RegExp(r'\r?\n'))
      .where((line) => !line.trim().startsWith('#'))
      .join('\n')
      .replaceAll(RegExp(r'\{[^}]*\}'), ' ')
      .replaceAll(RegExp(r'\[[^\]]*\]'), '');
  return normalizeForSearch('$title ${author ?? ''} $lyrics');
}
