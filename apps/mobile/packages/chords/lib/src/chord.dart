import 'notes.dart';

/// Un acorde: tónica, sufijo (calidad/extensiones) y bajo opcional. Ej.: `Em7b5`, `D/F#`.
class Chord {
  const Chord({required this.root, required this.suffix, this.bass});

  final int root;
  final String suffix;
  final int? bass;

  static final _root = RegExp('^($notePattern)');
  static final _bass = RegExp('/($notePattern)\$');

  /// Sufijos aceptados al *detectar* acordes en texto libre (importador).
  /// Cubre m, maj7, sus4, add9, dim, aug, °, ø, +, 7b5, 6/9, (add9)…
  static final _knownSuffix = RegExp(
    r'^(?:maj|min|mi|m|M|dim|aug|sus|add|no|omit|alt|[0-9]|[#b♯♭+\-°ø()/,Δ])*$',
  );

  /// Interpreta un acorde. Devuelve null si no empieza con una nota.
  /// Con [strict] además exige un sufijo reconocible (para distinguir acordes de palabras).
  static Chord? parse(String text, {bool strict = false}) {
    var t = text.trim();
    final rootMatch = _root.firstMatch(t);
    if (rootMatch == null) return null;
    final rootText = rootMatch.group(1)!;
    // "Eb" es Mi bemol, pero en "Ebm7" la "b" sigue siendo alteración: ambos casos son
    // correctos porque la alteración va pegada a la letra.
    t = t.substring(rootText.length);

    int? bass;
    final bassMatch = _bass.firstMatch(t);
    if (bassMatch != null) {
      bass = parseNote(bassMatch.group(1)!);
      t = t.substring(0, bassMatch.start);
    }
    if (strict && !_knownSuffix.hasMatch(t)) return null;
    return Chord(root: parseNote(rootText)!, suffix: t, bass: bass);
  }

  /// Nombre del acorde transpuesto, escrito con [spelling].
  String transpose(int semitones, Spelling spelling) {
    final root = noteName(this.root + semitones, spelling);
    final bass = this.bass == null ? '' : '/${noteName(this.bass! + semitones, spelling)}';
    return '$root$suffix$bass';
  }
}

/// Transpone el texto de un acorde. Lo que no sea acorde (`N.C.`, `x2`, `|`) queda igual,
/// y con 0 semitonos se respeta la escritura original del autor.
String transposeChord(String text, int semitones, Spelling spelling) {
  if (mod12(semitones) == 0) return text;
  final chord = Chord.parse(text);
  return chord == null ? text : chord.transpose(semitones, spelling);
}

/// true si [token] parece un acorde (detección estricta para el importador).
bool looksLikeChord(String token) {
  var t = token;
  if (t.length > 2 && t.startsWith('(') && t.endsWith(')')) t = t.substring(1, t.length - 1);
  return Chord.parse(t, strict: true) != null;
}
