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

/// Comentarios escritos sin señal (o aún sin confirmar), pendientes de enviar (PLAN §4).
/// `clientId` viaja a la API: reenviar el mismo comentario no lo duplica.
@DataClassName('OutboxComment')
class OutboxComments extends Table {
  TextColumn get clientId => text()();
  TextColumn get userId => text()();
  TextColumn get targetType => text()();
  TextColumn get targetId => text()();
  TextColumn get body => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// Mensaje si la API lo rechazó (no por falta de señal): ya no se reintenta solo.
  TextColumn get error => text().nullable()();

  @override
  Set<Column> get primaryKey => {clientId};
}

/// Caché para leer sin señal (PLAN §4 y §7): copia en JSON de lo que envía `GET /sync`.
@DataClassName('CachedSongRow')
class CachedSongs extends Table {
  TextColumn get id => text()();
  TextColumn get data => text()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CachedSetlistRow')
class CachedSetlists extends Table {
  TextColumn get id => text()();
  TextColumn get data => text()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CachedEventRow')
class CachedEvents extends Table {
  TextColumn get id => text()();
  TextColumn get data => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Datos sueltos de la caché, p. ej. `last_sync` (hora del servidor de la última sincronización).
class CacheMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// Lo que hay que escribir en la caché tras una sincronización.
class CacheWrite {
  const CacheWrite({
    required this.full,
    required this.lastSync,
    this.songs = const {},
    this.setlists = const {},
    this.events = const {},
    this.deletedSongs = const [],
    this.deletedSetlists = const [],
    this.deletedEvents = const [],
  });

  /// true: reemplaza todo lo guardado.
  final bool full;
  final String lastSync;
  final Map<String, String> songs;
  final Map<String, String> setlists;
  final Map<String, String> events;
  final List<String> deletedSongs;
  final List<String> deletedSetlists;
  final List<String> deletedEvents;
}

class CacheContents {
  const CacheContents(this.songs, this.setlists, this.events, this.lastSync);
  final List<String> songs;
  final List<String> setlists;
  final List<String> events;
  final String? lastSync;
}

@DriftDatabase(tables: [
  LocalNotes,
  PersonalKeys,
  OutboxComments,
  CachedSongs,
  CachedSetlists,
  CachedEvents,
  CacheMeta,
])
class LocalDatabase extends _$LocalDatabase {
  LocalDatabase(super.executor);

  /// Base de datos real en el almacenamiento de la app.
  factory LocalDatabase.open() => LocalDatabase(driftDatabase(name: 'idp_san_blas'));

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, to) async {
          if (from < 2) await m.createTable(outboxComments);
          if (from < 3) {
            await m.createTable(cachedSongs);
            await m.createTable(cachedSetlists);
            await m.createTable(cachedEvents);
            await m.createTable(cacheMeta);
          }
        },
      );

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

  // ---- Outbox de comentarios ----

  Future<void> addToOutbox({
    required String clientId,
    required String userId,
    required String targetType,
    required String targetId,
    required String body,
  }) =>
      into(outboxComments).insert(OutboxCommentsCompanion.insert(
        clientId: clientId,
        userId: userId,
        targetType: targetType,
        targetId: targetId,
        body: body,
      ));

  /// Pendientes de una conversación, del más viejo al más nuevo.
  Stream<List<OutboxComment>> watchOutbox({
    required String userId,
    required String targetType,
    required String targetId,
  }) {
    final query = select(outboxComments)
      ..where((o) =>
          o.userId.equals(userId) & o.targetType.equals(targetType) & o.targetId.equals(targetId))
      ..orderBy([(o) => OrderingTerm.asc(o.createdAt)]);
    return query.watch();
  }

  /// Todo lo que se puede reintentar (sin error), del más viejo al más nuevo.
  Future<List<OutboxComment>> outboxToSend(String userId) {
    final query = select(outboxComments)
      ..where((o) => o.userId.equals(userId) & o.error.isNull())
      ..orderBy([(o) => OrderingTerm.asc(o.createdAt)]);
    return query.get();
  }

  Future<void> setOutboxError(String clientId, String? error) =>
      (update(outboxComments)..where((o) => o.clientId.equals(clientId)))
          .write(OutboxCommentsCompanion(error: Value(error)));

  Future<void> removeFromOutbox(String clientId) =>
      (delete(outboxComments)..where((o) => o.clientId.equals(clientId))).go();
}

extension TeamCache on LocalDatabase {
  Future<CacheContents> readCache() async {
    final meta = await (select(cacheMeta)..where((m) => m.key.equals('last_sync')))
        .getSingleOrNull();
    return CacheContents(
      [for (final r in await select(cachedSongs).get()) r.data],
      [for (final r in await select(cachedSetlists).get()) r.data],
      [for (final r in await select(cachedEvents).get()) r.data],
      meta?.value,
    );
  }

  Future<void> writeCache(CacheWrite w) => transaction(() async {
        if (w.full) {
          await delete(cachedSongs).go();
          await delete(cachedSetlists).go();
          await delete(cachedEvents).go();
        }
        await batch((b) {
          for (final e in w.songs.entries) {
            b.insert(cachedSongs, CachedSongsCompanion.insert(id: e.key, data: e.value),
                mode: InsertMode.insertOrReplace);
          }
          for (final e in w.setlists.entries) {
            b.insert(cachedSetlists, CachedSetlistsCompanion.insert(id: e.key, data: e.value),
                mode: InsertMode.insertOrReplace);
          }
          for (final e in w.events.entries) {
            b.insert(cachedEvents, CachedEventsCompanion.insert(id: e.key, data: e.value),
                mode: InsertMode.insertOrReplace);
          }
          b.deleteWhere(cachedSongs, (t) => t.id.isIn(w.deletedSongs));
          b.deleteWhere(cachedSetlists, (t) => t.id.isIn(w.deletedSetlists));
          b.deleteWhere(cachedEvents, (t) => t.id.isIn(w.deletedEvents));
          b.insert(cacheMeta, CacheMetaCompanion.insert(key: 'last_sync', value: w.lastSync),
              mode: InsertMode.insertOrReplace);
        });
      });

  /// Al cerrar sesión: los datos del equipo no quedan en el teléfono.
  Future<void> clearCache() => transaction(() async {
        await delete(cachedSongs).go();
        await delete(cachedSetlists).go();
        await delete(cachedEvents).go();
        await delete(cacheMeta).go();
      });
}
