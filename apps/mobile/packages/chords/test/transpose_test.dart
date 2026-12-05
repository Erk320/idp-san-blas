import 'package:chords/chords.dart';
import 'package:test/test.dart';

/// Transpone de la tonalidad [from] a [to] usando la escritura de la tonalidad destino.
String tr(String chord, String from, String to) {
  final a = MusicKey.parse(from)!;
  final b = MusicKey.parse(to)!;
  return transposeChord(chord, a.semitonesTo(b), b.spelling);
}

void main() {
  group('notas', () {
    test('interpreta naturales, sostenidos y bemoles (ASCII y Unicode)', () {
      expect(parseNote('C'), 0);
      expect(parseNote('C#'), 1);
      expect(parseNote('Db'), 1);
      expect(parseNote('E♭'), 3);
      expect(parseNote('F♯'), 6);
      expect(parseNote('B'), 11);
      expect(parseNote('Cb'), 11);
      expect(parseNote('B#'), 0);
      expect(parseNote('H'), isNull);
      expect(parseNote('c'), isNull);
      expect(parseNote(''), isNull);
      expect(parseNote('C##'), isNull);
    });

    test('nombres según la escritura', () {
      expect(noteName(1, Spelling.sharps), 'C#');
      expect(noteName(1, Spelling.flats), 'Db');
      expect(noteName(6, Spelling.mixed), 'F#');
      expect(noteName(10, Spelling.mixed), 'Bb');
      expect(noteName(-1, Spelling.sharps), 'B');
      expect(noteName(25, Spelling.flats), 'Db');
    });
  });

  group('tonalidades', () {
    test('nombres canónicos', () {
      expect(MusicKey.parse('A#')!.name, 'Bb');
      expect(MusicKey.parse('Gb')!.name, 'F#');
      expect(MusicKey.parse('D#m')!.name, 'Ebm');
      expect(MusicKey.parse('Abm')!.name, 'G#m');
      expect(MusicKey.parse(' G ')!.name, 'G');
      expect(MusicKey.parse('H'), isNull);
      expect(MusicKey.parse('Gmaj'), isNull);
      expect(MusicKey.parse(''), isNull);
    });

    test('las tonalidades con bemoles usan bemoles', () {
      for (final k in ['F', 'Bb', 'Eb', 'Ab', 'Db', 'Dm', 'Gm', 'Cm', 'Fm', 'Bbm', 'Ebm']) {
        expect(MusicKey.parse(k)!.spelling, Spelling.flats, reason: k);
      }
    });

    test('las tonalidades con sostenidos usan sostenidos', () {
      for (final k in ['G', 'D', 'A', 'E', 'B', 'F#', 'Em', 'Bm', 'F#m', 'C#m', 'G#m']) {
        expect(MusicKey.parse(k)!.spelling, Spelling.sharps, reason: k);
      }
    });

    test('C y Am usan la escritura mixta', () {
      expect(MusicKey.parse('C')!.spelling, Spelling.mixed);
      expect(MusicKey.parse('Am')!.spelling, Spelling.mixed);
    });

    test('intervalo más corto entre tonalidades', () {
      final g = MusicKey.parse('G')!;
      expect(g.semitonesTo(MusicKey.parse('A')!), 2);
      expect(g.semitonesTo(MusicKey.parse('E')!), -3);
      expect(g.semitonesTo(MusicKey.parse('C#')!), 6);
      expect(g.semitonesTo(g), 0);
      expect(formatInterval(2), '+2');
      expect(formatInterval(-3), '-3');
      expect(formatInterval(0), '0');
    });

    test('igualdad y texto', () {
      expect(MusicKey.parse('A#'), MusicKey.parse('Bb'));
      expect(MusicKey.parse('A#').hashCode, MusicKey.parse('Bb').hashCode);
      expect(MusicKey.parse('Am'), isNot(MusicKey.parse('A')));
      expect('${MusicKey.parse('F#m')}', 'F#m');
      expect(const MusicKey(12), const MusicKey(0));
    });

    test('transponer una tonalidad conserva mayor/menor', () {
      expect(MusicKey.parse('G')!.transpose(2).name, 'A');
      expect(MusicKey.parse('Em')!.transpose(-2).name, 'Dm');
      expect(MusicKey.parse('C')!.transpose(-1).name, 'B');
      expect(MusicKey.parse('Bbm')!.transpose(14).name, 'Cm');
      expect(MusicKey.all(minor: true).map((k) => k.name), contains('F#m'));
      expect(MusicKey.all(minor: false), hasLength(12));
    });
  });

  group('acordes', () {
    test('interpreta tónica, sufijo y bajo', () {
      final c = Chord.parse('Em7b5')!;
      expect([c.root, c.suffix, c.bass], [4, 'm7b5', null]);
      final d = Chord.parse('D/F#')!;
      expect([d.root, d.suffix, d.bass], [2, '', 6]);
      final eb = Chord.parse('Ebmaj7/Bb')!;
      expect([eb.root, eb.suffix, eb.bass], [3, 'maj7', 10]);
      final six9 = Chord.parse('C6/9')!;
      expect([six9.root, six9.suffix, six9.bass], [0, '6/9', null]);
      expect(Chord.parse('N.C.'), isNull);
      expect(Chord.parse('x2'), isNull);
    });

    test('detección estricta distingue acordes de palabras', () {
      for (final c in ['G', 'Am', 'F#m7', 'Bb', 'Dsus4', 'Cadd9', 'Em7b5', 'G/B', 'D/F#',
          'Cmaj7', 'Bdim', 'C°', 'Aaug', 'E+', 'Asus2', 'Am(add9)', 'C6/9', 'Gm7', '(G)']) {
        expect(looksLikeChord(c), isTrue, reason: c);
      }
      for (final w in ['Dios', 'Amor', 'Bendito', 'Cristo', 'Gloria', 'El', 'Fe', 'A.', 'Do']) {
        expect(looksLikeChord(w), isFalse, reason: w);
      }
    });
  });

  group('transposición', () {
    test('mayores: subir un tono', () {
      expect(tr('G', 'G', 'A'), 'A');
      expect(tr('C', 'G', 'A'), 'D');
      expect(tr('D', 'G', 'A'), 'E');
      expect(tr('Em', 'G', 'A'), 'F#m');
      expect(tr('Bm', 'G', 'A'), 'C#m');
    });

    test('a tonalidad con bemoles escribe bemoles', () {
      expect(tr('G', 'G', 'F'), 'F');
      expect(tr('C', 'G', 'F'), 'Bb');
      expect(tr('D', 'G', 'F'), 'C');
      expect(tr('Em', 'G', 'F'), 'Dm');
      expect(tr('A', 'G', 'Eb'), 'F');
      expect(tr('D', 'G', 'Eb'), 'Bb');
      expect(tr('B7', 'G', 'Eb'), 'G7');
      expect(tr('E', 'G', 'Ab'), 'F');
      expect(tr('C#dim', 'D', 'Db'), 'Cdim');
    });

    test('a tonalidad con sostenidos escribe sostenidos', () {
      expect(tr('F', 'C', 'D'), 'G');
      expect(tr('Bb', 'C', 'D'), 'C');
      expect(tr('Eb', 'C', 'E'), 'G');
      expect(tr('Ab', 'Bb', 'B'), 'A');
      expect(tr('Bb', 'F', 'F#'), 'B');
      expect(tr('Gm', 'F', 'F#'), 'G#m');
      expect(tr('C', 'F', 'F#'), 'C#');
    });

    test('a C usa Bb y F# (escritura mixta)', () {
      expect(tr('A', 'D', 'C'), 'G');
      expect(tr('C', 'D', 'C'), 'Bb');
      expect(tr('E', 'D', 'C'), 'D');
      expect(tr('G#', 'D', 'C'), 'F#');
      expect(tr('F', 'D', 'C'), 'Eb');
    });

    test('acordes con bajo transponen ambas notas', () {
      expect(tr('D/F#', 'D', 'E'), 'E/G#');
      expect(tr('G/B', 'G', 'F'), 'F/A');
      expect(tr('C/E', 'C', 'Bb'), 'Bb/D');
      expect(tr('Am/G', 'C', 'Eb'), 'Cm/Bb');
      expect(tr('D/A', 'D', 'Db'), 'Db/Ab');
    });

    test('las extensiones se conservan', () {
      expect(tr('Cmaj7', 'C', 'D'), 'Dmaj7');
      expect(tr('Dsus4', 'D', 'E'), 'Esus4');
      expect(tr('Em7b5', 'G', 'A'), 'F#m7b5');
      expect(tr('Gadd9', 'G', 'Bb'), 'Bbadd9');
      expect(tr('A7sus4', 'D', 'Eb'), 'Bb7sus4');
      expect(tr('C6/9', 'C', 'G'), 'G6/9');
      expect(tr('F#m7(b5)', 'A', 'G'), 'Em7(b5)');
      expect(tr('Bbm(maj7)', 'F', 'E'), 'Am(maj7)');
      expect(tr('E7#9', 'A', 'Bb'), 'F7#9');
    });

    test('tonalidades menores', () {
      expect(tr('Am', 'Am', 'Bm'), 'Bm');
      expect(tr('F', 'Am', 'Bm'), 'G');
      expect(tr('E7', 'Am', 'Bm'), 'F#7');
      expect(tr('Am', 'Am', 'Dm'), 'Dm');
      expect(tr('G', 'Am', 'Dm'), 'C');
      expect(tr('E7', 'Am', 'Dm'), 'A7');
      expect(tr('F', 'Am', 'Dm'), 'Bb');
      expect(tr('Em', 'Em', 'Ebm'), 'Ebm');
      expect(tr('C', 'Em', 'Ebm'), 'B');
      expect(tr('D', 'Em', 'C#m'), 'B');
      expect(tr('Bm', 'Em', 'F#m'), 'C#m');
    });

    test('la entrada con bemoles o sostenidos da el mismo resultado', () {
      expect(tr('A#', 'G', 'A'), tr('Bb', 'G', 'A'));
      expect(tr('Gb/Db', 'E', 'G'), 'A/E');
      expect(tr('F#/C#', 'E', 'G'), 'A/E');
    });

    test('vuelta completa: subir y bajar 12 da lo mismo', () {
      for (final c in ['G', 'Bbmaj7', 'F#m7b5', 'D/F#', 'Esus4']) {
        expect(transposeChord(c, 12, Spelling.sharps), c);
        expect(transposeChord(c, -12, Spelling.flats), c);
        expect(transposeChord(c, 0, Spelling.flats), c, reason: 'sin cambio respeta el original');
      }
      expect(transposeChord('G', 14, Spelling.sharps), 'A');
      expect(transposeChord('G', -10, Spelling.sharps), 'A');
    });

    test('todas las tonalidades: G→X→G recupera el acorde', () {
      for (final target in MusicKey.all(minor: false)) {
        final g = MusicKey.parse('G')!;
        final up = g.semitonesTo(target);
        for (final c in ['G', 'Em7', 'C/E', 'D7sus4', 'Bm']) {
          final there = transposeChord(c, up, target.spelling);
          final back = transposeChord(there, -up, g.spelling);
          expect(back, c, reason: '$c → $there (en ${target.name}) → $back');
        }
      }
    });

    test('lo que no es acorde no se toca', () {
      for (final t in ['N.C.', 'x2', '|', '%', '(x3)', 'Repetir', '']) {
        expect(transposeChord(t, 3, Spelling.sharps), t);
      }
    });
  });
}
