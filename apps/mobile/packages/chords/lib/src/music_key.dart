import 'notes.dart';

const _majorNames = ['C', 'Db', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'Ab', 'A', 'Bb', 'B'];
const _minorNames = [
  'Cm', 'C#m', 'Dm', 'Ebm', 'Em', 'Fm', 'F#m', 'Gm', 'G#m', 'Am', 'Bbm', 'Bm', //
];

/// Tonalidades mayores que se escriben con bemoles (F, Bb, Eb, Ab, Db).
const _flatMajors = {1, 3, 5, 8, 10};

/// Tonalidad (tónica + mayor/menor) con nombre canónico: `G`, `Bb`, `F#m`…
class MusicKey {
  const MusicKey(int root, {this.minor = false}) : root = root % 12;

  /// Clase de altura de la tónica (C = 0).
  final int root;
  final bool minor;

  static final _pattern = RegExp('^($notePattern)(m?)\$');

  /// `G`, `Bb`, `A#` (→ Bb), `F#m`… Devuelve null si no es una tonalidad válida.
  static MusicKey? parse(String text) {
    final m = _pattern.firstMatch(text.trim());
    if (m == null) return null;
    return MusicKey(parseNote(m.group(1)!)!, minor: m.group(2) == 'm');
  }

  /// Las 12 tonalidades mayores o menores, en orden cromático desde C.
  static List<MusicKey> all({required bool minor}) =>
      [for (var i = 0; i < 12; i++) MusicKey(i, minor: minor)];

  String get name => (minor ? _minorNames : _majorNames)[root];

  /// Cómo escribir los acordes en esta tonalidad.
  Spelling get spelling {
    if (minor && root == 3) return Spelling.flats; // Ebm
    final relativeMajor = minor ? mod12(root + 3) : root;
    if (relativeMajor == 0) return Spelling.mixed; // C / Am
    return _flatMajors.contains(relativeMajor) ? Spelling.flats : Spelling.sharps;
  }

  MusicKey transpose(int semitones) => MusicKey(mod12(root + semitones), minor: minor);

  /// Semitonos para ir de esta tonalidad a [other], en el rango -5..+6.
  int semitonesTo(MusicKey other) => shortestInterval(other.root - root);

  @override
  bool operator ==(Object other) =>
      other is MusicKey && other.root == root && other.minor == minor;

  @override
  int get hashCode => Object.hash(root, minor);

  @override
  String toString() => name;
}

/// Normaliza un intervalo al rango -5..+6 (lo más corto; +6 antes que -6).
int shortestInterval(int semitones) {
  final m = mod12(semitones);
  return m > 6 ? m - 12 : m;
}

/// Texto como "+2", "-3" o "0".
String formatInterval(int semitones) => semitones > 0 ? '+$semitones' : '$semitones';
