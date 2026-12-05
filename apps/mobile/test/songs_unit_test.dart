import 'package:chords/chords.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idp_san_blas/core/router.dart';
import 'package:idp_san_blas/features/auth/auth_controller.dart';
import 'package:idp_san_blas/features/songs/data/song.dart';
import 'package:idp_san_blas/features/songs/song_editor_screen.dart';
import 'package:idp_san_blas/features/songs/song_notes_tab.dart';
import 'package:idp_san_blas/features/songs/songs_providers.dart';
import 'package:idp_san_blas/features/songs/widgets/chord_sheet.dart';

import 'support/fakes.dart';

List<String> words(String line) => [
      for (final w in splitIntoWords(parseLyricLine(line).segments))
        w.map((p) => p.chord == null ? p.text : '[${p.chord}]${p.text}').join(),
    ];

void main() {
  group('palabras del visor', () {
    test('cada palabra lleva su acorde', () {
      expect(words('[G]Cuán grande es [D]Él'), ['[G]Cuán ', 'grande ', 'es ', '[D]Él']);
    });

    test('un acorde a mitad de palabra no la parte', () {
      expect(words('Mi cora[C]zón te a[G/B]laba'), ['Mi ', 'cora[C]zón ', 'te ', 'a[G/B]laba']);
    });

    test('acordes sin letra quedan separados', () {
      expect(words('[G] [D] [Em]'), ['[G] ', '[D] ', '[Em]']);
      expect(words('[G][D]Hola'), ['[G]', '[D]Hola']);
    });

    test('la letra se conserva completa', () {
      const line = '[A]Santo,  santo [E/G#]es el Se[F#m]ñor';
      expect(words(line).join().replaceAll(RegExp(r'\[[^\]]*\]'), ''), parseLyricLine(line).lyrics);
    });
  });

  test('cabecera de tono', () {
    expect(keyHeader('G', 0), 'Tono: G (original)');
    expect(keyHeader('G', 2), 'Tono: A (original G, +2)');
    expect(keyHeader('G', -2), 'Tono: F (original G, -2)');
    expect(keyHeader('A#', 1), 'Tono: B (original Bb, +1)');
    expect(keyHeader('Em', -1), 'Tono: Ebm (original Em, -1)');
    expect(keyHeader('G', 12), 'Tono: G (original)');
    expect(keyHeader('??', 3), 'Tono: ??');
  });

  group('editor', () {
    test('validaciones iguales a la API', () {
      expect(validateSongTitle(' '), isNotNull);
      expect(validateSongTitle('Santo'), isNull);
      expect(validateSongTitle('x' * 201), isNotNull);
      expect(validateBpm(''), isNull);
      expect(validateBpm('72'), isNull);
      expect(validateBpm('7.5'), isNotNull);
      expect(validateBpm('19'), isNotNull);
      expect(validateBpm('301'), isNotNull);
      expect(validateTimeSignature('6/8'), isNull);
      expect(validateTimeSignature(''), isNull);
      expect(validateTimeSignature('cuatro'), isNotNull);
      expect(validateReferenceUrl(''), isNull);
      expect(validateReferenceUrl('https://youtu.be/abc'), isNull);
      expect(validateReferenceUrl('youtu.be/abc'), isNotNull);
      expect(validateReferenceUrl('ftp://x.com'), isNotNull);
      expect(validateTags(List.generate(21, (i) => 't$i').join(',')), isNotNull);
      expect(validateTags('x' * 31), isNotNull);
      expect(validateTags('a, b'), isNull);
    });

    test('etiquetas normalizadas como en la API', () {
      expect(parseTags(' Adoración , lenta,, adoración '), ['adoración', 'lenta']);
      expect(parseTags(''), isEmpty);
    });

    test('todos los tonos del selector los acepta la API', () {
      final apiKey = RegExp(r'^[A-G](#|b)?m?$');
      expect(kAllKeys, hasLength(24));
      expect(kAllKeys.every(apiKey.hasMatch), isTrue);
    });

    test('al editar se envían los vacíos como null para borrarlos', () {
      const input = SongInput(title: 'T', originalKey: 'G', content: 'x');
      expect(input.toJson().containsKey('author'), isFalse);
      expect(input.toJson(forUpdate: true)['author'], isNull);
      expect(input.toJson(forUpdate: true).containsKey('author'), isTrue);
    });
  });

  test('el editor es solo para admin', () {
    const user = SignedIn(testUser);
    const admin = SignedIn(testAdmin);
    expect(authRedirect(user, '/inicio/nueva'), '/inicio');
    expect(authRedirect(user, '/inicio/alabanza/s1/editar'), '/inicio');
    expect(authRedirect(user, '/inicio/alabanza/s1'), isNull);
    expect(authRedirect(admin, '/inicio/nueva'), isNull);
    expect(authRedirect(admin, '/inicio/alabanza/s1/editar'), isNull);
  });

  test('fecha de las notas', () {
    expect(formatNoteDate(DateTime(2026, 12, 5, 8, 3)), '05/12/2026 08:03');
  });

  test('filtros de la lista', () {
    const q = SongQuery();
    expect(q.isEmpty, isTrue);
    expect(q.copyWith(tag: () => 'lenta').isEmpty, isFalse);
    expect(q.copyWith(q: 'santo'), const SongQuery(q: 'santo'));
    expect(const SongQuery(key: 'G').copyWith(key: () => null), q);
  });
}
