/// Importador inteligente: convierte una alabanza copiada de internet con los acordes
/// "encima de la letra" a ChordPro.
///
/// ```text
/// Coro:
/// G           D
/// Cuán grande es Él
/// ```
/// →
/// ```text
/// {start_of_chorus: Coro}
/// [G]Cuán grande es [D]Él
/// {end_of_chorus}
/// ```
library;

import 'chord.dart';

/// Tokens que pueden aparecer en una línea de acordes sin ser acordes.
final _fillers = RegExp(r'^(?:\||\|\||-+|/|x\d+|\(x\d+\)|%|:\||\|:)$', caseSensitive: false);

final _header = RegExp(
  r'^[\[\(]?\s*(coro|estribillo|chorus|pre[\s-]?coro|pre[\s-]?chorus|puente|bridge|'
  r'estrofa|verso|verse|intro|introducci[oó]n|interludio|instrumental|final|outro|tag|vamp)'
  // Tras la palabra solo se admite un número o una repetición: "Estrofa 2", "Coro x2".
  r'(?:\s+(?:\d+|x\s*\d+|\(x\s*\d+\)))?\s*[\]\)]?\s*:?\s*$',
  caseSensitive: false,
);

/// true si toda la línea son acordes (y separadores como `|` o `x2`), con al menos un acorde.
bool isChordLine(String line) {
  final tokens = line.trim().split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
  if (tokens.isEmpty) return false;
  var chords = 0;
  for (final t in tokens) {
    if (looksLikeChord(t)) {
      chords++;
    } else if (!_fillers.hasMatch(t)) {
      return false;
    }
  }
  return chords > 0;
}

/// Convierte texto con acordes encima de la letra a ChordPro. Las líneas que ya son
/// ChordPro o letra sin acordes se conservan.
String importChordsOverLyrics(String input) {
  final lines = input.replaceAll('\t', '    ').split(RegExp(r'\r?\n'));
  final out = <String>[];
  String? openEnd; // directiva para cerrar la sección abierta
  var sectionHasContent = false;

  void closeSection() {
    if (openEnd != null) out.add(openEnd!);
    openEnd = null;
    sectionHasContent = false;
  }

  for (var i = 0; i < lines.length; i++) {
    final line = lines[i].trimRight();
    final trimmed = line.trim();

    if (trimmed.isEmpty) {
      // Una línea en blanco termina la sección (la letra suelta que sigue no es parte del coro).
      if (openEnd != null && sectionHasContent) closeSection();
      out.add('');
      continue;
    }

    final header = _header.firstMatch(trimmed);
    if (header != null && !isChordLine(trimmed)) {
      closeSection();
      final label = trimmed.replaceAll(RegExp(r'^[\[\(]\s*|\s*[\]\)]?\s*:?\s*$'), '');
      final kind = header.group(1)!.toLowerCase();
      if (kind.startsWith('coro') || kind == 'estribillo' || kind == 'chorus') {
        out.add('{start_of_chorus: $label}');
        openEnd = '{end_of_chorus}';
      } else if (kind == 'puente' || kind == 'bridge') {
        out.add('{start_of_bridge: $label}');
        openEnd = '{end_of_bridge}';
      } else if (kind.startsWith('estrofa') ||
          kind.startsWith('verso') ||
          kind.startsWith('verse') ||
          kind.startsWith('pre')) {
        out.add('{start_of_verse: $label}');
        openEnd = '{end_of_verse}';
      } else {
        out.add('{comment: $label}');
      }
      continue;
    }

    if (isChordLine(line)) {
      final next = i + 1 < lines.length ? lines[i + 1].trimRight() : null;
      final nextIsLyric = next != null &&
          next.trim().isNotEmpty &&
          !isChordLine(next) &&
          _header.firstMatch(next.trim()) == null;
      out.add(mergeChordLine(line, nextIsLyric ? next : '').trimRight());
      if (nextIsLyric) i++;
      sectionHasContent = true;
      continue;
    }

    out.add(line);
    sectionHasContent = true;
  }
  closeSection();

  // Sin líneas en blanco al inicio/final ni repetidas.
  final text = out.join('\n').replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  return text;
}

/// Inserta los acordes de [chordLine] en [lyric] según su columna. Sin letra, devuelve
/// los acordes separados por un espacio: `[G] [D] [Em]`.
String mergeChordLine(String chordLine, String lyric) {
  final matches = RegExp(r'\S+').allMatches(chordLine).toList();
  if (lyric.trim().isEmpty) {
    return [
      for (final m in matches)
        if (looksLikeChord(m.group(0)!)) '[${m.group(0)!.replaceAll(RegExp(r'^\(|\)$'), '')}]',
    ].join(' ');
  }
  var result = lyric;
  for (final m in matches.reversed) {
    var token = m.group(0)!;
    if (!looksLikeChord(token)) continue;
    if (token.startsWith('(') && token.endsWith(')')) token = token.substring(1, token.length - 1);
    final pos = m.start;
    if (result.length < pos) result = result.padRight(pos);
    result = '${result.substring(0, pos)}[$token]${result.substring(pos)}';
  }
  return result;
}
