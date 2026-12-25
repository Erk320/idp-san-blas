import 'package:chords/chords.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/local_database.dart';
import '../../core/providers.dart';
import '../../core/sync/team_data_controller.dart';
import '../auth/auth_controller.dart';
import 'data/song.dart';
import 'data/songs_repository.dart';

final songsRepositoryProvider = Provider<SongsRepository>(
  (ref) => HttpSongsRepository(ref.watch(dioProvider)),
);

// ---- Lista y filtros ----

final songQueryProvider = NotifierProvider<SongQueryController, SongQuery>(
  SongQueryController.new,
);

class SongQueryController extends Notifier<SongQuery> {
  @override
  SongQuery build() => const SongQuery();

  void setText(String q) => state = state.copyWith(q: q);

  /// Tocar el filtro activo lo quita.
  void toggleTag(String tag) => state = state.copyWith(tag: () => state.tag == tag ? null : tag);
  void toggleKey(String key) => state = state.copyWith(key: () => state.key == key ? null : key);
  void clear() => state = const SongQuery();
}

/// Todas las alabanzas (sin filtros), desde la caché del teléfono: base de la lista y de
/// los chips de filtro.
final allSongsProvider = FutureProvider<List<SongSummary>>(
  (ref) async => (await ref.watch(teamDataProvider.future)).songList,
);

/// Resultado de la búsqueda, en el teléfono (también sin señal): título, autor y letra.
final songResultsProvider = FutureProvider<List<SongSummary>>((ref) async {
  final query = ref.watch(songQueryProvider);
  final data = await ref.watch(teamDataProvider.future);
  return [
    for (final s in data.searchSongs(query.q))
      if ((query.tag == null || s.tags.contains(query.tag)) &&
          (query.key == null || s.originalKey == query.key))
        s,
  ];
});

/// Etiquetas y tonos disponibles para los chips de filtro.
final songFacetsProvider = Provider<({List<String> tags, List<String> keys})>((ref) {
  final all = ref.watch(allSongsProvider).valueOrNull ?? const <SongSummary>[];
  final tags = {for (final s in all) ...s.tags}.toList()..sort();
  final keys = {for (final s in all) s.originalKey}.toList()..sort();
  return (tags: tags, keys: keys);
});

/// Una alabanza: de la caché; si aún no está (recién creada), del servidor.
final songProvider = FutureProvider.autoDispose.family<Song, String>((ref, id) async {
  final cached = (await ref.watch(teamDataProvider.future)).songs[id];
  return cached ?? ref.read(songsRepositoryProvider).get(id);
});

/// Tras crear, editar, borrar o restaurar: sincroniza la caché (las pantallas se actualizan).
Future<void> invalidateSongs(WidgetRef ref, [String? id]) => syncTeamData(ref);

// ---- Tono personal (solo en este teléfono) ----

final personalKeyProvider =
    AsyncNotifierProvider.autoDispose.family<PersonalKeyController, int, String>(
  PersonalKeyController.new,
);

/// Semitonos que el músico sube o baja una alabanza en su propia vista.
class PersonalKeyController extends AutoDisposeFamilyAsyncNotifier<int, String> {
  @override
  Future<int> build(String songId) async {
    final user = ref.watch(currentUserProvider);
    if (user == null) return 0;
    return ref.read(localDatabaseProvider).personalSemitones(user.id, songId);
  }

  /// Se guarda en el rango −5…+6 (el intervalo más corto).
  Future<void> set(int semitones) async {
    final value = shortestInterval(semitones);
    state = AsyncData(value);
    final user = ref.read(currentUserProvider);
    if (user != null) {
      await ref.read(localDatabaseProvider).setPersonalSemitones(user.id, arg, value);
    }
  }
}

/// Tono base de la vista: el asignado en el setlist (con el modo de la alabanza) o el original.
/// Devuelve null si el original no se puede interpretar.
MusicKey? baseKey(String originalKey, [String? assignedKey]) {
  final original = MusicKey.parse(originalKey);
  if (original == null) return null;
  final assigned = assignedKey == null ? null : MusicKey.parse(assignedKey);
  if (assigned == null) return original;
  return MusicKey(assigned.root, minor: original.minor);
}

/// Cabecera de tono con los tres niveles: original → asignado → ajuste personal.
///
/// - "Tono: G (original)" · "Tono: A (original G, +2)"
/// - "Tono: A (asignado; original G)" · "Tono: Bb (asignado A, +1; original G)"
String keyHeader(String originalKey, int semitones, {String? assignedKey}) {
  final original = MusicKey.parse(originalKey);
  if (original == null) return 'Tono: $originalKey';
  final base = baseKey(originalKey, assignedKey)!;
  final current = base.transpose(semitones);
  final personal = mod12(semitones) != 0;
  if (base == original) {
    return personal
        ? 'Tono: ${current.name} (original ${original.name}, ${formatInterval(semitones)})'
        : 'Tono: ${original.name} (original)';
  }
  return personal
      ? 'Tono: ${current.name} (asignado ${base.name}, ${formatInterval(semitones)}; '
          'original ${original.name})'
      : 'Tono: ${base.name} (asignado; original ${original.name})';
}

// ---- Preferencias del visor ----

class SongViewSettings {
  const SongViewSettings({this.fontSize = 18, this.showChords = true});
  final double fontSize;
  final bool showChords;
}

const kMinFontSize = 12.0;
const kMaxFontSize = 40.0;

final songViewSettingsProvider = NotifierProvider<SongViewSettingsController, SongViewSettings>(
  SongViewSettingsController.new,
);

class SongViewSettingsController extends Notifier<SongViewSettings> {
  static const _fontKey = 'song_font_size';
  static const _chordsKey = 'song_show_chords';

  @override
  SongViewSettings build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return SongViewSettings(
      fontSize: prefs.getDouble(_fontKey) ?? 18,
      showChords: prefs.getBool(_chordsKey) ?? true,
    );
  }

  Future<void> changeFontSize(double delta) async {
    final size = (state.fontSize + delta).clamp(kMinFontSize, kMaxFontSize).toDouble();
    state = SongViewSettings(fontSize: size, showChords: state.showChords);
    await ref.read(sharedPreferencesProvider).setDouble(_fontKey, size);
  }

  Future<void> toggleChords() async {
    state = SongViewSettings(fontSize: state.fontSize, showChords: !state.showChords);
    await ref.read(sharedPreferencesProvider).setBool(_chordsKey, state.showChords);
  }
}

// ---- Mis notas (locales) ----

final songNotesProvider = StreamProvider.autoDispose.family<List<LocalNote>, String>((ref, songId) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const []);
  return ref.watch(localDatabaseProvider).watchNotes(
        userId: user.id,
        targetType: 'song',
        targetId: songId,
      );
});

// ---- Modo escenario ----

class StageSettings {
  const StageSettings({this.enabled = false, this.fontSize = 28, this.speed = 3});

  /// Vista simplificada con letra grande y auto-scroll (en "Tocar").
  final bool enabled;
  final double fontSize;

  /// Velocidad del auto-scroll, de 1 a 10.
  final int speed;

  /// Píxeles por segundo del auto-scroll.
  double get pixelsPerSecond => 6.0 + speed * 6.0;

  StageSettings copyWith({bool? enabled, double? fontSize, int? speed}) => StageSettings(
        enabled: enabled ?? this.enabled,
        fontSize: fontSize ?? this.fontSize,
        speed: speed ?? this.speed,
      );
}

const kStageMinFont = 18.0;
const kStageMaxFont = 64.0;
const kStageMaxSpeed = 10;

final stageSettingsProvider =
    NotifierProvider<StageSettingsController, StageSettings>(StageSettingsController.new);

class StageSettingsController extends Notifier<StageSettings> {
  static const _enabledKey = 'stage_enabled';
  static const _fontKey = 'stage_font_size';
  static const _speedKey = 'stage_speed';

  @override
  StageSettings build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return StageSettings(
      enabled: prefs.getBool(_enabledKey) ?? false,
      fontSize: prefs.getDouble(_fontKey) ?? 28,
      speed: prefs.getInt(_speedKey) ?? 3,
    );
  }

  Future<void> toggle() async {
    state = state.copyWith(enabled: !state.enabled);
    await ref.read(sharedPreferencesProvider).setBool(_enabledKey, state.enabled);
  }

  Future<void> changeFontSize(double delta) async {
    final size = (state.fontSize + delta).clamp(kStageMinFont, kStageMaxFont).toDouble();
    state = state.copyWith(fontSize: size);
    await ref.read(sharedPreferencesProvider).setDouble(_fontKey, size);
  }

  Future<void> changeSpeed(int delta) async {
    final speed = (state.speed + delta).clamp(1, kStageMaxSpeed);
    state = state.copyWith(speed: speed);
    await ref.read(sharedPreferencesProvider).setInt(_speedKey, speed);
  }
}
