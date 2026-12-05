import 'package:chords/chords.dart';
import 'package:flutter/material.dart';

/// Parte de una palabra con el acorde que cae sobre ella (si hay).
typedef WordPart = ({String? chord, String text});

/// Agrupa los segmentos de una línea en palabras para que el salto de línea
/// nunca parta una palabra, aunque un acorde caiga a mitad de ella ("cora[C]zón").
List<List<WordPart>> splitIntoWords(List<ChordSegment> segments) {
  final words = <List<WordPart>>[];
  var current = <WordPart>[];
  var endsWithSpace = true;

  for (final segment in segments) {
    // Trozos que terminan en espacio: "Cuán ", "grande ", "es ".
    final pieces = RegExp(r'\S*\s*').allMatches(segment.text).map((m) => m[0]!).toList()
      ..removeWhere((p) => p.isEmpty);
    if (pieces.isEmpty) pieces.add('');

    for (final (i, piece) in pieces.indexed) {
      final chord = i == 0 ? segment.chord : null;
      // Un acorde sin letra ([G] [D]) también es su propia "palabra".
      if (endsWithSpace || current.isEmpty || (chord != null && piece.isEmpty)) {
        if (current.isNotEmpty) words.add(current);
        current = [];
      }
      current.add((chord: chord, text: piece));
      endsWithSpace = piece.isEmpty || piece.endsWith(' ') || piece.endsWith('\t');
    }
  }
  if (current.isNotEmpty) words.add(current);
  return words;
}

/// Letra con acordes encima, transpuesta [semitones] y escrita con [spelling].
class ChordSheet extends StatelessWidget {
  const ChordSheet({
    super.key,
    required this.document,
    this.semitones = 0,
    this.spelling = Spelling.sharps,
    this.fontSize = 18,
    this.showChords = true,
  });

  final ChordProDocument document;
  final int semitones;
  final Spelling spelling;
  final double fontSize;

  /// false = vista solo letra (cantantes).
  final bool showChords;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lyricStyle = theme.textTheme.bodyLarge!.copyWith(fontSize: fontSize, height: 1.25);
    final chordStyle = lyricStyle.copyWith(
      fontWeight: FontWeight.bold,
      color: theme.colorScheme.primary,
      fontSize: fontSize * 0.9,
    );
    final styles = _Styles(
      lyric: lyricStyle,
      chord: chordStyle,
      comment: lyricStyle.copyWith(
        fontStyle: FontStyle.italic,
        color: theme.colorScheme.onSurfaceVariant,
        fontSize: fontSize * 0.85,
      ),
      label: theme.textTheme.labelLarge!.copyWith(
        color: theme.colorScheme.secondary,
        fontSize: fontSize * 0.75,
        letterSpacing: 1.2,
      ),
      tab: lyricStyle.copyWith(fontFamily: 'monospace', fontSize: fontSize * 0.8),
      accent: theme.colorScheme.primary,
    );

    if (document.sections.isEmpty) {
      return Text('Esta alabanza todavía no tiene letra.', style: styles.comment);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, section) in document.sections.indexed) ...[
          if (i > 0) SizedBox(height: fontSize * 0.8),
          _section(section, styles),
        ],
      ],
    );
  }

  Widget _section(ChordProSection section, _Styles s) {
    final label = section.label ??
        switch (section.kind) {
          SectionKind.chorus => 'Coro',
          SectionKind.bridge => 'Puente',
          _ => null,
        };
    final lines = <Widget>[
      if (label != null) Text(label.toUpperCase(), style: s.label),
      for (final line in section.lines)
        if (_line(line, section.kind, s) case final widget?) widget,
    ];
    final body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: lines);
    if (section.kind != SectionKind.chorus) return body;
    // El coro se distingue con una barra lateral.
    return Container(
      padding: const EdgeInsets.only(left: 12),
      decoration: BoxDecoration(border: Border(left: BorderSide(color: s.accent, width: 3))),
      child: body,
    );
  }

  Widget? _line(ChordProLine line, SectionKind kind, _Styles s) {
    switch (line) {
      case BlankLine():
        return SizedBox(height: fontSize * 0.6);
      case CommentLine(:final text):
        return Text(text, style: s.comment);
      case ChorusReference(:final label):
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text('↻ ${label ?? 'Coro'}', style: s.label),
        );
      case LyricLine():
        if (kind == SectionKind.tab) {
          // Las tablaturas no se pueden partir: se desplazan de lado.
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Text(line.lyrics, style: s.tab, softWrap: false),
          );
        }
        if (!showChords || !line.hasChords) {
          if (line.isChordsOnly) return null; // solo letra: se omiten líneas de acordes
          return Text(line.lyrics, style: s.lyric);
        }
        return _chordLine(line, s);
    }
  }

  Widget _chordLine(LyricLine line, _Styles s) {
    final onlyChords = line.isChordsOnly;
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Wrap(
        children: [
          for (final word in splitIntoWords(line.segments))
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final part in word)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        // Espacio final: dos acordes seguidos nunca se tocan.
                        part.chord == null
                            ? ''
                            : '${transposeChord(part.chord!, semitones, spelling)} ',
                        style: s.chord,
                      ),
                      if (!onlyChords) Text(part.text, style: s.lyric),
                    ],
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Styles {
  const _Styles({
    required this.lyric,
    required this.chord,
    required this.comment,
    required this.label,
    required this.tab,
    required this.accent,
  });

  final TextStyle lyric;
  final TextStyle chord;
  final TextStyle comment;
  final TextStyle label;
  final TextStyle tab;
  final Color accent;
}
