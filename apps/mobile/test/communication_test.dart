import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idp_san_blas/core/network/api_exception.dart';
import 'package:idp_san_blas/core/realtime/realtime_controller.dart';
import 'package:idp_san_blas/core/realtime/sse.dart';
import 'package:idp_san_blas/core/router.dart';
import 'package:idp_san_blas/features/announcements/data/announcement.dart';
import 'package:idp_san_blas/features/auth/auth_controller.dart';
import 'package:idp_san_blas/features/comments/comment_thread.dart';
import 'package:idp_san_blas/features/comments/comments_providers.dart';
import 'package:idp_san_blas/features/comments/data/comment.dart';

import 'support/fakes.dart';

const songTarget = CommentTarget.song('s1');

Future<void> openTab(WidgetTester tester, String label) =>
    tapOn(tester, find.widgetWithText(NavigationDestination, label));

Future<void> openSongChat(WidgetTester tester) async {
  await tapOn(tester, find.widgetWithText(ListTile, 'Cuán grande es Él'));
  await tapOn(tester, find.widgetWithText(Tab, 'Chat'));
}

Future<void> sendComment(WidgetTester tester, String body) async {
  await tester.enterText(fieldByKey('comment_input'), body);
  await tester.pump();
  // Sin ensureVisible: en las pestañas desplazaría el carrusel horizontal a la siguiente.
  await tester.tap(find.byKey(const Key('comment_send')));
  await tester.pumpAndSettle();
}

Future<void> chooseMenu(WidgetTester tester, Key menu, String option) async {
  await tapOn(tester, find.byKey(menu));
  await tapOn(tester, find.text(option).last);
}

Finder badgeWith(String count) =>
    find.descendant(of: find.byKey(const Key('unread_badge')), matching: find.text(count));

Announcement announcement(String id, String title,
        {bool read = false, bool pinned = false, int day = 9}) =>
    Announcement(
      id: id,
      title: title,
      body: 'Detalles de $title',
      read: read,
      pinned: pinned,
      createdAt: DateTime(2026, 12, day, 10),
      authorName: 'Pastor Juan',
      authorAvatarKey: 'dove_blue',
    );

void main() {
  group('unidades', () {
    test('parseSse arma eventos y omite los keep-alive', () async {
      final events = await parseSse(Stream.fromIterable([
        'event: ready',
        'data: {}',
        '',
        ': keep-alive',
        'event: comment',
        'data: {"action":"created",',
        'data: "n":1}',
        '',
        'data: no es json',
        '',
      ])).toList();
      expect(events.map((e) => e.type), ['ready', 'comment', 'message']);
      expect(events[1].data, {'action': 'created', 'n': 1});
      expect(events[2].data, isEmpty);
    });

    test('reconexión exponencial: 1, 2, 4, 8, 16 y luego 30 s', () {
      expect([for (var i = 0; i < 8; i++) reconnectDelay(i).inSeconds],
          [1, 2, 4, 8, 16, 30, 30, 30]);
    });

    test('upsertComment mantiene el orden y reemplaza por id', () {
      Comment c(String id, int minute, [String body = 'x']) => Comment(
            id: id,
            target: songTarget,
            body: body,
            createdAt: DateTime(2026, 12, 10, 18, minute),
            author: bobAuthor,
          );
      var list = [c('b', 2), c('a', 1)];
      list = upsertComment(list, c('c', 3));
      list = upsertComment(list, c('a', 1, 'editado'));
      list = upsertComment(list, c('z', 0));
      expect(list.map((e) => e.id), ['c', 'b', 'a', 'z']);
      expect(list[2].body, 'editado');
    });

    test('hora de los comentarios', () {
      final today = DateTime(2026, 12, 10);
      expect(formatCommentTime(DateTime(2026, 12, 10, 9, 5), today), 'hoy 09:05');
      expect(formatCommentTime(DateTime(2026, 12, 9, 21, 30), today), 'ayer 21:30');
      expect(formatCommentTime(DateTime(2026, 12, 6, 18), today), 'dom 6 dic 18:00');
    });

    test('solo el admin entra a "Nuevo comunicado"', () {
      expect(authRedirect(const SignedIn(testUser), '/comunicados/nuevo'), '/comunicados');
      expect(authRedirect(const SignedIn(testAdmin), '/comunicados/nuevo'), isNull);
    });
  });

  group('Chat de la alabanza', () {
    testWidgets('dos teléfonos ven el mismo mensaje sin recargar (criterio de la fase)',
        (tester) async {
      final repo = FakeCommunicationRepository();
      final realtime = FakeRealtimeSource();
      repo.seed(songTarget, '¿La tocamos en A?');
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser),
          communication: repo, realtime: realtime);
      await openSongChat(tester);

      expect(find.text('¿La tocamos en A?'), findsOneWidget);
      expect(find.text('@bob · hoy 18:01'), findsOneWidget);
      expect(find.byKey(const Key('comments_offline')), findsNothing, reason: 'en vivo');

      // Otro teléfono publica: llega por el stream, sin recargar.
      final calls = repo.calls.length;
      final other = repo.seed(songTarget, 'Sí, en A va bien');
      realtime.emit('comment', {'action': 'created', 'comment': commentJson(other)});
      await tester.pumpAndSettle();
      expect(find.text('Sí, en A va bien'), findsOneWidget);
      expect(repo.calls.length, calls, reason: 'no volvió a pedir la lista');

      // Y lo que escribe este teléfono aparece en su conversación.
      await sendComment(tester, 'Perfecto, gracias');
      expect(find.text('Perfecto, gracias'), findsOneWidget);
      expect(repo.calls, contains('create:song:s1:Perfecto, gracias'));
      expect(find.textContaining('Pendiente'), findsNothing);

      // El mismo comentario llega también por el stream: no se duplica.
      final mine = repo.stored.last;
      realtime.emit('comment', {'action': 'created', 'comment': commentJson(mine)});
      await tester.pumpAndSettle();
      expect(find.text('Perfecto, gracias'), findsOneWidget);
    });

    testWidgets('sin señal queda en el outbox y se envía al reconectar', (tester) async {
      final repo = FakeCommunicationRepository();
      final realtime = FakeRealtimeSource();
      final db = await pumpApp(tester, FakeAuthRepository(signedInAs: testUser),
          communication: repo, realtime: realtime);
      await openSongChat(tester);

      repo.failWith = sinConexion;
      realtime.offline = true;
      realtime.drop();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('comments_offline')), findsOneWidget);

      await sendComment(tester, 'Llego 10 min tarde');
      expect(find.text('Llego 10 min tarde'), findsOneWidget);
      expect(find.text('Pendiente: se enviará al volver la conexión'), findsOneWidget);
      final pending = await tester.runAsync(() => db.outboxToSend(testUser.id));
      expect(pending!.single.body, 'Llego 10 min tarde');

      // Vuelve la señal: al reconectar (espera exponencial) se envía solo.
      repo.failWith = null;
      realtime.offline = false;
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('comments_offline')), findsNothing);
      expect(find.text('Pendiente: se enviará al volver la conexión'), findsNothing);
      expect(find.text('Llego 10 min tarde'), findsOneWidget);
      expect(repo.stored.where((c) => c.body == 'Llego 10 min tarde'), hasLength(1));
      expect(await tester.runAsync(() => db.outboxToSend(testUser.id)), isEmpty);
    });

    testWidgets('rechazado por la API: muestra el error y se puede descartar', (tester) async {
      final repo = FakeCommunicationRepository();
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser), communication: repo);
      await openSongChat(tester);

      repo.failWith = const ApiException(
        'ALABANZA_NO_ENCONTRADA',
        'No se encontró la alabanza.',
        statusCode: 404,
      );
      await sendComment(tester, 'Hola');
      expect(find.text('No se encontró la alabanza.'), findsOneWidget);

      await tapOn(tester, find.byTooltip('Opciones del comentario pendiente'));
      await tapOn(tester, find.text('Descartar'));
      expect(find.text('Hola'), findsNothing);
    });

    testWidgets('el autor edita y borra el suyo; no puede tocar los ajenos', (tester) async {
      final repo = FakeCommunicationRepository();
      final realtime = FakeRealtimeSource();
      final others = repo.seed(songTarget, 'De Bob');
      final mine = repo.seed(songTarget, 'Mío', author: repo.me);
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser),
          communication: repo, realtime: realtime);
      await openSongChat(tester);

      expect(find.byKey(ValueKey('comment_menu_${others.id}')), findsNothing);

      await chooseMenu(tester, ValueKey('comment_menu_${mine.id}'), 'Editar');
      await tester.enterText(fieldByKey('comment_edit_field'), 'Mío (corregido)');
      await tapOn(tester, find.text('Guardar'));
      expect(find.text('Mío (corregido)'), findsOneWidget);
      expect(find.text('@ana · hoy 18:02 · editado'), findsOneWidget);

      await chooseMenu(tester, ValueKey('comment_menu_${mine.id}'), 'Borrar');
      await tapOn(tester, find.text('Borrar').last);
      expect(find.text('Mío (corregido)'), findsNothing);
      expect(repo.calls, contains('delete:${mine.id}'));

      // Un borrado hecho en otro teléfono también desaparece en vivo.
      realtime.emit('comment', {'action': 'deleted', 'comment': commentJson(others)});
      await tester.pumpAndSettle();
      expect(find.text('De Bob'), findsNothing);
      expect(find.text('Aún no hay comentarios. Pregunta o comenta algo de esta alabanza.'),
          findsOneWidget);
    });

    testWidgets('el admin puede borrar comentarios ajenos', (tester) async {
      final repo = FakeCommunicationRepository();
      final others = repo.seed(songTarget, 'Spam');
      await pumpApp(tester, FakeAuthRepository(signedInAs: testAdmin), communication: repo);
      await openSongChat(tester);

      await tapOn(tester, find.byKey(ValueKey('comment_menu_${others.id}')));
      expect(find.text('Editar'), findsNothing, reason: 'solo el autor edita');
      await tapOn(tester, find.text('Borrar'));
      expect(find.textContaining('Bob Díaz'), findsWidgets, reason: 'avisa de quién es');
      await tapOn(tester, find.text('Borrar').last);
      expect(find.text('Spam'), findsNothing);
    });

    testWidgets('pagina hacia atrás con "Ver mensajes anteriores"', (tester) async {
      final repo = FakeCommunicationRepository(pageSize: 2);
      for (final body in ['uno', 'dos', 'tres']) {
        repo.seed(songTarget, body);
      }
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser), communication: repo);
      await openSongChat(tester);

      expect(find.text('tres'), findsOneWidget);
      expect(find.text('dos'), findsOneWidget);
      expect(find.text('uno'), findsNothing);
      await tapOn(tester, find.byKey(const Key('comments_more')));
      expect(find.text('uno'), findsOneWidget);
      expect(find.byKey(const Key('comments_more')), findsNothing);
    });

    testWidgets('reintenta conectarse con espera exponencial', (tester) async {
      final realtime = FakeRealtimeSource()..offline = true;
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser), realtime: realtime);
      expect(realtime.connects, 1);
      await tester.pump(const Duration(seconds: 1));
      expect(realtime.connects, 2);
      await tester.pump(const Duration(seconds: 1));
      expect(realtime.connects, 2, reason: 'ahora espera 2 s');
      await tester.pump(const Duration(seconds: 1));
      expect(realtime.connects, 3);
      realtime.offline = false;
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(realtime.connects, 4);
      expect(realtime.isOpen, isTrue);
    });
  });

  group('Chat del setlist y del día', () {
    testWidgets('el setlist tiene su conversación', (tester) async {
      final repo = FakeCommunicationRepository();
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser), communication: repo);
      await openTab(tester, 'Setlists');
      await tapOn(tester, find.text('Culto dom 13 dic'));
      await tapOn(tester, find.byKey(const Key('setlist_chat')));

      expect(tester.widget<Text>(find.byKey(const Key('chat_subject'))).data, 'Culto dom 13 dic');
      expect(find.text('Aún no hay comentarios de este setlist.'), findsOneWidget);
      await sendComment(tester, 'Ensayamos el sábado');
      expect(repo.calls, contains('create:setlist:sl1:Ensayamos el sábado'));
      expect(find.text('Ensayamos el sábado'), findsOneWidget);

      await tapOn(tester, find.byType(BackButton));
      expect(find.byKey(const Key('play_setlist')), findsOneWidget);
    });

    testWidgets('mensajes sin leer del setlist: aviso en la pestaña, la lista y el chat',
        (tester) async {
      const target = CommentTarget.setlist('sl1');
      final repo = FakeCommunicationRepository()..unreadSetlists['sl1'] = 2;
      final realtime = FakeRealtimeSource();
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser),
          communication: repo, realtime: realtime);

      Finder badge(String key) => find.byKey(Key(key));
      String label(String key) =>
          (tester.widget<Badge>(badge(key)).label! as Text).data!;
      expect(label('setlists_unread_badge'), '2');

      await openTab(tester, 'Setlists');
      expect(badge('chat_unread_sl1'), findsOneWidget, reason: 'en la lista');
      expect(find.byKey(const Key('list_chat_unread_sl2')), findsNothing);

      await tapOn(tester, find.text('Culto dom 13 dic'));
      expect(find.descendant(
        of: find.byKey(const Key('setlist_chat')),
        matching: badge('chat_unread_sl1'),
      ), findsOneWidget);

      // Abrir el chat lo marca como leído y apaga los avisos.
      await tapOn(tester, find.byKey(const Key('setlist_chat')));
      expect(repo.readMarks, ['setlist:sl1']);
      // Con el chat abierto, lo que llega también queda leído.
      final live = repo.seed(target, 'Llego 10 min tarde');
      realtime.emit('comment', {'action': 'created', 'comment': commentJson(live)});
      await tester.pumpAndSettle();
      expect(find.text('Llego 10 min tarde'), findsOneWidget);
      expect(repo.readMarks, ['setlist:sl1', 'setlist:sl1']);

      await tapOn(tester, find.byType(BackButton));
      expect(badge('chat_unread_sl1'), findsNothing);
      expect(badge('setlists_unread_badge'), findsNothing);

      // Con el chat cerrado, un mensaje nuevo vuelve a encender el aviso en vivo.
      repo.unreadSetlists['sl1'] = 1;
      final other = repo.seed(target, '¿Ensayamos el sábado?');
      realtime.emit('comment', {'action': 'created', 'comment': commentJson(other)});
      await tester.pumpAndSettle();
      expect(label('chat_unread_sl1'), '1');
      expect(label('setlists_unread_badge'), '1');
    });

    testWidgets('el día del calendario tiene su conversación', (tester) async {
      final repo = FakeCommunicationRepository();
      repo.seed(const CommentTarget.day('2026-12-13'), 'Traigo el cajón');
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser), communication: repo);
      await openTab(tester, 'Calendario');
      await tapOn(tester, find.byKey(const ValueKey('day_2026-12-13')));
      await tapOn(tester, find.byKey(const Key('day_chat')));

      expect(tester.widget<Text>(find.byKey(const Key('chat_subject'))).data,
          'Domingo 13 de diciembre');
      expect(find.text('Traigo el cajón'), findsOneWidget);
      expect(repo.calls, contains('comments:day:2026-12-13'));
    });
  });

  group('Comunicados', () {
    testWidgets('el ícono brilla con los no leídos y se apaga al leerlos', (tester) async {
      final repo = FakeCommunicationRepository(announcements: [
        announcement('a1', 'Ensayo sábado'),
        announcement('a2', 'Reglamento', pinned: true, day: 1),
        announcement('a3', 'Bienvenidos', read: true, day: 2),
      ]);
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser), communication: repo);

      expect(badgeWith('2'), findsOneWidget);
      expect(find.byKey(const Key('unread_glow')), findsOneWidget);
      await openTab(tester, 'Comunicados');
      expect(find.byKey(const Key('add_announcement')), findsNothing, reason: 'solo admin');

      // Fijado primero; los no leídos marcados.
      expect(
        tester.getTopLeft(find.text('Reglamento')).dy,
        lessThan(tester.getTopLeft(find.text('Ensayo sábado')).dy),
      );
      expect(find.byKey(const ValueKey('unread_a1')), findsOneWidget);
      expect(find.byKey(const ValueKey('unread_a3')), findsNothing);

      await tapOn(tester, find.text('Ensayo sábado'));
      expect(find.text('Detalles de Ensayo sábado'), findsOneWidget);
      expect(find.byKey(const ValueKey('unread_a1')), findsNothing);
      expect(repo.calls, contains('read:a1'));
      expect(badgeWith('1'), findsOneWidget);

      await tapOn(tester, find.byKey(const Key('mark_all_read')));
      expect(find.byKey(const Key('unread_badge')), findsNothing);
      expect(find.byKey(const Key('unread_glow')), findsNothing);
    });

    testWidgets('un comunicado nuevo llega en vivo', (tester) async {
      final repo = FakeCommunicationRepository();
      final realtime = FakeRealtimeSource();
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser),
          communication: repo, realtime: realtime);
      await openTab(tester, 'Comunicados');
      expect(find.text('Todavía no hay comunicados.'), findsOneWidget);
      expect(find.byKey(const Key('unread_badge')), findsNothing);

      repo.addAnnouncement(announcement('a9', 'Culto especial', day: 10));
      realtime.emit('announcement', {'action': 'created', 'id': 'a9'});
      await tester.pumpAndSettle();
      expect(badgeWith('1'), findsOneWidget);
      expect(find.text('Culto especial'), findsOneWidget);
    });

    testWidgets('sin evento en vivo, el conteo se consulta cada minuto', (tester) async {
      final repo = FakeCommunicationRepository();
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser), communication: repo);
      expect(find.byKey(const Key('unread_badge')), findsNothing);
      repo.addAnnouncement(announcement('a9', 'Culto especial', day: 10));
      await tester.pump(const Duration(seconds: 61));
      await tester.pumpAndSettle();
      expect(badgeWith('1'), findsOneWidget);
    });

    testWidgets('el admin publica un comunicado fijado', (tester) async {
      final repo = FakeCommunicationRepository(announcements: [
        announcement('a3', 'Bienvenidos', read: true),
      ]);
      await pumpApp(tester, FakeAuthRepository(signedInAs: testAdmin), communication: repo);
      await openTab(tester, 'Comunicados');
      await tapOn(tester, find.byKey(const Key('add_announcement')));

      await tapOn(tester, find.byKey(const Key('announcement_publish')));
      expect(find.text('Escribe un título.'), findsOneWidget);
      expect(find.text('Escribe el mensaje.'), findsOneWidget);

      await tester.enterText(fieldByKey('announcement_title'), 'Ensayo general');
      await tester.enterText(fieldByKey('announcement_body'), 'Sábado 17:00 en el templo.');
      await tapOn(tester, find.byKey(const Key('announcement_pinned')));
      await tapOn(tester, find.byKey(const Key('announcement_publish')));

      expect(repo.calls, contains('announce:Ensayo general:true'));
      expect(find.text('Comunicado publicado.'), findsOneWidget);
      expect(find.text('Ensayo general'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Ensayo general')).dy,
        lessThan(tester.getTopLeft(find.text('Bienvenidos')).dy),
      );
      expect(find.byKey(const Key('unread_badge')), findsNothing, reason: 'el autor ya lo leyó');
    });

    testWidgets('el error al publicar se muestra en el formulario', (tester) async {
      final repo = FakeCommunicationRepository();
      await pumpApp(tester, FakeAuthRepository(signedInAs: testAdmin), communication: repo);
      await openTab(tester, 'Comunicados');
      await tapOn(tester, find.byKey(const Key('add_announcement')));
      await tester.enterText(fieldByKey('announcement_title'), 'Hola');
      await tester.enterText(fieldByKey('announcement_body'), 'Texto');
      repo.failWith = sinConexion;
      await tapOn(tester, find.byKey(const Key('announcement_publish')));
      expect(find.byKey(const Key('announcement_error')), findsOneWidget);
      expect(find.byKey(const Key('announcement_publish')), findsOneWidget);
    });
  });
}
