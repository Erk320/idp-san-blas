import 'package:chords/chords.dart';
import 'package:test/test.dart';

void main() {
  group('líneas', () {
    test('divide acordes y letra', () {
      expect(parseLyricLine('[G]Cuán grande es [D]Él').segments, const [
        ChordSegment('G', 'Cuán grande es '),
        ChordSegment('D', 'Él'),
      ]);
    });

    test('texto antes del primer acorde y acordes a mitad de palabra', () {
      expect(parseLyricLine('Mi cora[C]zón te a[G/B]laba').segments, const [
        ChordSegment(null, 'Mi cora'),
        ChordSegment('C', 'zón te a'),
        ChordSegment('G/B', 'laba'),
      ]);
    });

    test('línea solo de acordes', () {
      final l = parseLyricLine('[G] [D] [Em] [C]');
      expect(l.isChordsOnly, isTrue);
      expect(l.segments.map((s) => s.chord), ['G', 'D', 'Em', 'C']);
      expect(l.segments.last, const ChordSegment('C', ''));
    });

    test('acordes seguidos y corchete sin cerrar', () {
      expect(parseLyricLine('[G][D]Hola').segments, const [
        ChordSegment('G', ''),
        ChordSegment('D', 'Hola'),
      ]);
      expect(parseLyricLine('Hola [G sin cerrar').segments, const [
        ChordSegment(null, 'Hola [G sin cerrar'),
      ]);
      expect(parseLyricLine('[ ]Vacío').segments, const [ChordSegment(null, 'Vacío')]);
    });

    test('igualdad y texto de segmentos', () {
      expect(const ChordSegment('G', 'a').hashCode, const ChordSegment('G', 'a').hashCode);
      expect(const ChordSegment('G', 'a'), isNot(const ChordSegment('D', 'a')));
      expect('${const ChordSegment('G', 'Hola')}', '[G]"Hola"');
      expect('${const ChordSegment(null, 'Hola')}', '"Hola"');
    });

    test('letra sin acordes', () {
      final l = parseLyricLine('Santo, santo, santo');
      expect(l.hasChords, isFalse);
      expect(l.lyrics, 'Santo, santo, santo');
    });
  });

  group('documento', () {
    const song = '''
{title: Cuán grande es Él}
{key: G}
# comentario del archivo
[G]Señor mi Dios, al con[C]templar los [G]cielos

{start_of_chorus}
[G]Mi corazón en[C]tona la can[G]ción

{end_of_chorus}
{comment: Repetir 2 veces}
{chorus}
{sob: Puente}
[Em]Y cuando pienso
{eob}
{start_of_tab}
e|---3---|
{end_of_tab}
''';

    test('secciones, comentarios y metadatos', () {
      final doc = parseChordPro(song);
      expect(doc.meta, {'title': 'Cuán grande es Él', 'key': 'G'});
      expect(doc.sections.map((s) => s.kind), [
        SectionKind.none,
        SectionKind.chorus,
        SectionKind.none,
        SectionKind.bridge,
        SectionKind.tab,
      ]);
      expect(doc.sections[1].lines, hasLength(1), reason: 'sin líneas en blanco al borde');
      expect(doc.sections[2].lines.first, isA<CommentLine>());
      expect(doc.sections[2].lines.last, isA<ChorusReference>());
      expect(doc.sections[3].label, 'Puente');
      final tab = doc.sections[4].lines.single as LyricLine;
      expect(tab.hasChords, isFalse);
      expect(tab.lyrics, 'e|---3---|');
    });

    test('directivas cortas y en mayúsculas; desconocidas se ignoran', () {
      final doc = parseChordPro('{SOC: Coro}\n[A]La\n{EOC}\n{x_custom: y}\n{c: Nota}');
      expect(doc.sections.first.kind, SectionKind.chorus);
      expect(doc.sections.first.label, 'Coro');
      expect((doc.sections.last.lines.single as CommentLine).text, 'Nota');
    });

    test('líneas en blanco repetidas cuentan como una', () {
      final doc = parseChordPro('A\n\n\n\nB\r\nC');
      expect(doc.sections.single.lines.map((l) => l.runtimeType), [
        LyricLine,
        BlankLine,
        LyricLine,
        LyricLine,
      ]);
    });

    test('texto vacío', () {
      expect(parseChordPro('').sections, isEmpty);
      expect(parseChordPro('\n\n').sections, isEmpty);
    });

    test('texto plano para búsquedas', () {
      expect(
        chordProToPlainText('{title: X}\n[G]Mi cora[C]zón\n\n{c: nota}\n[G] [D]\nfin'),
        'Mi corazón\nfin',
      );
    });
  });
}
