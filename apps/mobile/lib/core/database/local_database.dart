import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'local_database.g.dart';

/// Notas privadas: viven solo en este teléfono y nunca se suben (PLAN §4 y §7).
/// Llevan el usuario que las escribió por si dos personas comparten el teléfono.
@DataClassName('LocalNote')
class LocalNotes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get userId => text()();
  TextColumn get username => text()();

  /// `song`, `setlist` o `day`, igual que los comentarios de la nube.
  TextColumn get targetType => text()();
  TextColumn get targetId => text()();
  TextColumn get body => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Ajuste personal de tono por usuario y alabanza, en semitonos (solo en el teléfono).
class PersonalKeys extends Table {
  TextColumn get userId => text()();
  TextColumn get songId => text()();
  IntColumn get semitones => integer()();

  @override
  Set<Column> get primaryKey => {userId, songId};
}

@DriftDatabase(tables: [LocalNotes, PersonalKeys])
class LocalDatabase extends _$LocalDatabase {
  LocalDatabase(super.executor);

  /// Base de datos real en el almacenamiento de la app.
  factory LocalDatabase.open() => LocalDatabase(driftDatabase(name: 'idp_san_blas'));

  @override
  int get schemaVersion => 1;

  // ---- Notas locales ----

  /// Notas del usuario para un elemento, de la más nueva a la más vieja.
  Stream<List<LocalNote>> watchNotes({
    required String userId,
    required String targetType,
    required String targetId,
  }) {
    final query = select(localNotes)
      ..where((n) =>
          n.userId.equals(userId) & n.targetType.equals(targetType) & n.targetId.equals(targetId))
      ..orderBy([(n) => OrderingTerm.desc(n.createdAt), (n) => OrderingTerm.desc(n.id)]);
    return query.watch();
  }

  Future<int> addNote({
    required String userId,
    required String username,
    required String targetType,
    required String targetId,
    required String body,
  }) =>
      into(localNotes).insert(LocalNotesCompanion.insert(
        userId: userId,
        username: username,
        targetType: targetType,
        targetId: targetId,
        body: body,
      ));

  /// Edita o borra solo si la nota es del usuario indicado.
  Future<void> updateNote(int id, String userId, String body) =>
      (update(localNotes)..where((n) => n.id.equals(id) & n.userId.equals(userId)))
          .write(LocalNotesCompanion(body: Value(body)));

  Future<void> deleteNote(int id, String userId) =>
      (delete(localNotes)..where((n) => n.id.equals(id) & n.userId.equals(userId))).go();

  // ---- Tono personal ----

  Future<int> personalSemitones(String userId, String songId) async {
    final row = await (select(personalKeys)
          ..where((k) => k.userId.equals(userId) & k.songId.equals(songId)))
        .getSingleOrNull();
    return row?.semitones ?? 0;
  }

  /// Guarda el ajuste; 0 (tono original) borra la fila.
  Future<void> setPersonalSemitones(String userId, String songId, int semitones) async {
    if (semitones == 0) {
      await (delete(personalKeys)..where((k) => k.userId.equals(userId) & k.songId.equals(songId)))
          .go();
    } else {
      await into(personalKeys).insertOnConflictUpdate(
        PersonalKeysCompanion.insert(userId: userId, songId: songId, semitones: semitones),
      );
    }
  }
}
