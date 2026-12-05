import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idp_san_blas/core/database/local_database.dart';

void main() {
  late LocalDatabase db;

  setUp(() => db = LocalDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('las notas son de cada usuario y de cada alabanza', () async {
    await db.addNote(userId: 'u1', username: 'ana', targetType: 'song', targetId: 's1', body: 'A');
    await db.addNote(userId: 'u1', username: 'ana', targetType: 'song', targetId: 's1', body: 'B');
    await db.addNote(userId: 'u2', username: 'beto', targetType: 'song', targetId: 's1', body: 'X');
    await db.addNote(userId: 'u1', username: 'ana', targetType: 'song', targetId: 's2', body: 'Y');

    final notes = await db.watchNotes(userId: 'u1', targetType: 'song', targetId: 's1').first;
    expect(notes.map((n) => n.body), ['B', 'A'], reason: 'la más nueva primero');
    expect(notes.first.username, 'ana');
  });

  test('editar y borrar solo afecta notas propias', () async {
    final id = await db.addNote(
        userId: 'u1', username: 'ana', targetType: 'song', targetId: 's1', body: 'Original');
    await db.updateNote(id, 'u2', 'Ajena');
    await db.deleteNote(id, 'u2');
    var notes = await db.watchNotes(userId: 'u1', targetType: 'song', targetId: 's1').first;
    expect(notes.single.body, 'Original');

    await db.updateNote(id, 'u1', 'Editada');
    notes = await db.watchNotes(userId: 'u1', targetType: 'song', targetId: 's1').first;
    expect(notes.single.body, 'Editada');

    await db.deleteNote(id, 'u1');
    notes = await db.watchNotes(userId: 'u1', targetType: 'song', targetId: 's1').first;
    expect(notes, isEmpty);
  });

  test('tono personal por usuario y alabanza', () async {
    expect(await db.personalSemitones('u1', 's1'), 0);
    await db.setPersonalSemitones('u1', 's1', 2);
    await db.setPersonalSemitones('u1', 's1', -3);
    await db.setPersonalSemitones('u2', 's1', 5);
    expect(await db.personalSemitones('u1', 's1'), -3);
    expect(await db.personalSemitones('u2', 's1'), 5);
    await db.setPersonalSemitones('u1', 's1', 0);
    expect(await db.personalSemitones('u1', 's1'), 0);
    expect(await db.select(db.personalKeys).get(), hasLength(1));
  });
}
