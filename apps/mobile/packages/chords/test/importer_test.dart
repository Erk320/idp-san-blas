import 'package:chords/chords.dart';
import 'package:test/test.dart';

void main() {
  test('detecta líneas de acordes', () {
    expect(isChordLine('G        D        Em   C'), isTrue);
    expect(isChordLine('  Am7  |  D/F#  |  G  x2'), isTrue);
    expect(isChordLine('(G)   (D)'), isTrue);
    expect(isChordLine('Cuán grande es Él'), isFalse);
    expect(isChordLine('A Dios sea la gloria'), isFalse);
    expect(isChordLine('| x2 |'), isFalse, reason: 'sin acordes');
    expect(isChordLine(''), isFalse);
  });

  test('inserta los acordes según la columna', () {
    expect(
      mergeChordLine('G              D', 'Cuán grande es Él'),
      '[G]Cuán grande es [D]Él',
    );
    expect(mergeChordLine('      C', 'Mi corazón'), 'Mi cor[C]azón');
    expect(mergeChordLine('G   D          A', 'Hola'), '[G]Hola[D]           [A]');
    expect(mergeChordLine('G   (D)   x2', ''), '[G] [D]');
  });

  test('convierte una alabanza completa con secciones', () {
    const input = '''
Intro:
G   D   Em   C

Estrofa 1:
G                 C              G
Señor mi Dios, al contemplar los cielos
Em D
el firmamento

Coro:
G          C         G
Mi corazón entona la canción
Coro de ángeles canta
''';
    expect(importChordsOverLyrics(input), '''
{comment: Intro}
[G] [D] [Em] [C]

{start_of_verse: Estrofa 1}
[G]Señor mi Dios, al [C]contemplar los [G]cielos
[Em]el [D]firmamento
{end_of_verse}

{start_of_chorus: Coro}
[G]Mi corazón [C]entona la [G]canción
Coro de ángeles canta
{end_of_chorus}''');
  });

  test('una línea en blanco cierra la sección y la letra suelta queda fuera', () {
    const input = 'Coro\nG\nSanto\n\nOtra estrofa sin título';
    expect(
      importChordsOverLyrics(input),
      '{start_of_chorus: Coro}\n[G]Santo\n{end_of_chorus}\n\nOtra estrofa sin título',
    );
  });

  test('variantes de encabezados', () {
    expect(importChordsOverLyrics('[Puente]\nEm\nY cuando'),
        '{start_of_bridge: Puente}\n[Em]Y cuando\n{end_of_bridge}');
    expect(importChordsOverLyrics('CORO x2:\nA\nLa'),
        '{start_of_chorus: CORO x2}\n[A]La\n{end_of_chorus}');
    expect(importChordsOverLyrics('Pre-coro\nD\nYa'),
        '{start_of_verse: Pre-coro}\n[D]Ya\n{end_of_verse}');
  });

  test('acordes al final sin letra y tabulaciones', () {
    expect(importChordsOverLyrics('G\tD\n'), '[G] [D]');
    expect(importChordsOverLyrics('G     D\nG     D'), '[G] [D]\n[G] [D]');
  });

  test('el texto que ya es ChordPro o sin acordes se conserva', () {
    const chordPro = '{start_of_chorus}\n[G]Ya está\n{end_of_chorus}';
    expect(importChordsOverLyrics(chordPro), chordPro);
    expect(importChordsOverLyrics('Solo letra\nsin acordes'), 'Solo letra\nsin acordes');
  });

  test('el resultado se puede leer con el parser', () {
    final doc = parseChordPro(importChordsOverLyrics('Coro:\nG      D\nCuán grande'));
    final line = doc.sections.single.lines.single as LyricLine;
    expect(line.segments.map((s) => s.chord), ['G', 'D']);
    expect(line.lyrics, 'Cuán grande');
  });
}
