/// Parser de ChordPro: `[G]Cuán grande es [D]Él`, `{start_of_chorus}`, `{comment: …}`.
library;

enum SectionKind { none, verse, chorus, bridge, tab }

/// Trozo de una línea: un acorde opcional seguido del texto que va debajo.
class ChordSegment {
  const ChordSegment(this.chord, this.text);
  final String? chord;
  final String text;

  @override
  bool operator ==(Object other) =>
      other is ChordSegment && other.chord == chord && other.text == text;

  @override
  int get hashCode => Object.hash(chord, text);

  @override
  String toString() => chord == null ? '"$text"' : '[$chord]"$text"';
}

sealed class ChordProLine {
  const ChordProLine();
}

class LyricLine extends ChordProLine {
  const LyricLine(this.segments);
  final List<ChordSegment> segments;

  bool get hasChords => segments.any((s) => s.chord != null);

  /// Solo la letra (sin acordes).
  String get lyrics => segments.map((s) => s.text).join();

  /// true si la línea solo tiene acordes (p. ej. una introducción).
  bool get isChordsOnly => hasChords && lyrics.trim().isEmpty;
}

class CommentLine extends ChordProLine {
  const CommentLine(this.text);
  final String text;
}

class BlankLine extends ChordProLine {
  const BlankLine();
}

/// `{chorus}`: repetir el coro.
class ChorusReference extends ChordProLine {
  const ChorusReference([this.label]);
  final String? label;
}

class ChordProSection {
  ChordProSection(this.kind, [this.label]);
  final SectionKind kind;
  final String? label;
  final List<ChordProLine> lines = [];
}

class ChordProDocument {
  const ChordProDocument(this.sections, this.meta);
  final List<ChordProSection> sections;

  /// Metadatos: title, artist, key, tempo, time, capo…
  final Map<String, String> meta;

  Iterable<ChordProLine> get lines => sections.expand((s) => s.lines);
}

const _starts = {
  'start_of_chorus': SectionKind.chorus,
  'soc': SectionKind.chorus,
  'start_of_verse': SectionKind.verse,
  'sov': SectionKind.verse,
  'start_of_bridge': SectionKind.bridge,
  'sob': SectionKind.bridge,
  'start_of_tab': SectionKind.tab,
  'sot': SectionKind.tab,
};
const _ends = {
  'end_of_chorus', 'eoc', 'end_of_verse', 'eov', 'end_of_bridge', 'eob', 'end_of_tab', 'eot', //
};
const _comments = {'comment', 'c', 'comment_italic', 'ci', 'comment_box', 'cb', 'highlight'};
const _metaAliases = {
  't': 'title',
  'st': 'subtitle',
  'title': 'title',
  'subtitle': 'subtitle',
  'artist': 'artist',
  'key': 'key',
  'tempo': 'tempo',
  'time': 'time',
  'capo': 'capo',
};

ChordProDocument parseChordPro(String source) {
  final sections = <ChordProSection>[];
  final meta = <String, String>{};
  var current = ChordProSection(SectionKind.none);

  void close() {
    _trimBlankLines(current.lines);
    if (current.lines.isNotEmpty || current.kind != SectionKind.none) sections.add(current);
    current = ChordProSection(SectionKind.none);
  }

  for (final raw in source.split(RegExp(r'\r?\n'))) {
    final line = raw.trimRight();
    final trimmed = line.trim();

    if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
      final body = trimmed.substring(1, trimmed.length - 1);
      final colon = body.indexOf(':');
      final name = (colon < 0 ? body : body.substring(0, colon)).trim().toLowerCase();
      final value = colon < 0 ? null : body.substring(colon + 1).trim();
      final label = (value == null || value.isEmpty) ? null : value;

      if (_starts.containsKey(name)) {
        close();
        current = ChordProSection(_starts[name]!, label);
      } else if (_ends.contains(name)) {
        close();
      } else if (name == 'chorus') {
        current.lines.add(ChorusReference(label));
      } else if (_comments.contains(name)) {
        if (label != null) current.lines.add(CommentLine(label));
      } else if (_metaAliases.containsKey(name) && label != null) {
        meta[_metaAliases[name]!] = label;
      }
      continue;
    }
    if (trimmed.startsWith('#')) continue; // comentario del archivo ChordPro
    if (trimmed.isEmpty) {
      current.lines.add(const BlankLine());
      continue;
    }
    current.lines.add(
      current.kind == SectionKind.tab ? LyricLine([ChordSegment(null, line)]) : parseLyricLine(line),
    );
  }
  close();
  return ChordProDocument(sections, meta);
}

/// Divide una línea en segmentos acorde + texto. Un `[` sin cerrar se trata como texto.
LyricLine parseLyricLine(String line) {
  final segments = <ChordSegment>[];
  String? chord;
  final text = StringBuffer();
  var i = 0;
  while (i < line.length) {
    final open = line.indexOf('[', i);
    final close = open < 0 ? -1 : line.indexOf(']', open + 1);
    if (open < 0 || close < 0) {
      text.write(line.substring(i));
      break;
    }
    text.write(line.substring(i, open));
    if (chord != null || text.isNotEmpty) segments.add(ChordSegment(chord, text.toString()));
    text.clear();
    final inner = line.substring(open + 1, close).trim();
    chord = inner.isEmpty ? null : inner;
    i = close + 1;
  }
  if (chord != null || text.isNotEmpty) segments.add(ChordSegment(chord, text.toString()));
  return LyricLine(segments);
}

/// Texto plano para buscar: sin acordes ni directivas (igual que el servidor).
String chordProToPlainText(String source) => parseChordPro(source)
    .lines
    .whereType<LyricLine>()
    .map((l) => l.lyrics.trim())
    .where((l) => l.isNotEmpty)
    .join('\n');

void _trimBlankLines(List<ChordProLine> lines) {
  while (lines.isNotEmpty && lines.first is BlankLine) {
    lines.removeAt(0);
  }
  while (lines.isNotEmpty && lines.last is BlankLine) {
    lines.removeLast();
  }
  // Varias líneas en blanco seguidas cuentan como una.
  for (var i = lines.length - 1; i > 0; i--) {
    if (lines[i] is BlankLine && lines[i - 1] is BlankLine) lines.removeAt(i);
  }
}
