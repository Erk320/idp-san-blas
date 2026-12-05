/// Cómo escribir las notas alteradas.
enum Spelling {
  /// C# D# F# G# A#
  sharps,

  /// Db Eb Gb Ab Bb
  flats,

  /// Para C / Am: Db Eb F# Ab Bb (acordes prestados más comunes).
  mixed,
}

const _names = {
  Spelling.sharps: ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'],
  Spelling.flats: ['C', 'Db', 'D', 'Eb', 'E', 'F', 'Gb', 'G', 'Ab', 'A', 'Bb', 'B'],
  Spelling.mixed: ['C', 'Db', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'Ab', 'A', 'Bb', 'B'],
};

const _letters = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11};

/// Expresión para una nota: letra mayúscula y una alteración opcional.
const notePattern = r'[A-G](?:#|b|♯|♭)?';

/// Clase de altura 0..11 (C = 0). Acepta `#`, `b`, `♯`, `♭`. Devuelve null si no es una nota.
int? parseNote(String text) {
  if (text.isEmpty) return null;
  final base = _letters[text[0]];
  if (base == null) return null;
  final rest = text.substring(1);
  final shift = switch (rest) {
    '' => 0,
    '#' || '♯' => 1,
    'b' || '♭' => -1,
    _ => null,
  };
  if (shift == null) return null;
  return mod12(base + shift);
}

String noteName(int pitchClass, Spelling spelling) => _names[spelling]![mod12(pitchClass)];

int mod12(int n) => ((n % 12) + 12) % 12;
