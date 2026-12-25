import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idp_san_blas/core/network/api_exception.dart';
import 'package:idp_san_blas/features/comments/data/comment.dart';
import 'package:idp_san_blas/features/songs/data/song.dart';

import 'support/fakes.dart';

Future<void> openSong(WidgetTester tester, String title) async {
  final song = find.widgetWithText(ListTile, title);
  await tester.scrollUntilVisible(song, 100, scrollable: find.byType(Scrollable).last);
  await tapOn(tester, song);
}

void main() {
  group('Inicio sin esperar al servidor', () {
    testWidgets('con la cuenta guardada entra al instante aunque el servidor no responda',
        (tester) async {
      final auth = FakeAuthRepository(signedInAs: testUser)..meGate = Completer<void>();
      await pumpApp(tester, auth);
      expect(find.widgetWithText(ListTile, 'Cuán grande es Él'), findsOneWidget);
      expect(auth.calls, contains('me'), reason: 'confirma la cuenta en segundo plano');

      auth.meGate!.complete();
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'Cuán grande es Él'), findsOneWidget);
    });

    testWidgets('si el servidor ya no acepta la cuenta, vuelve al login', (tester) async {
      final auth = FakeAuthRepository(signedInAs: testUser)
        ..meGate = Completer<void>()
        ..meFailsWith = const ApiException('CUENTA_DESHABILITADA', 'Tu cuenta fue deshabilitada.');
      await pumpApp(tester, auth);
      expect(find.widgetWithText(ListTile, 'Cuán grande es Él'), findsOneWidget);

      auth.meGate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Tu cuenta fue deshabilitada.'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Cuán grande es Él'), findsNothing);
    });
  });

  group('Enlace de referencia', () {
    final withLink = Song(
      id: 's1',
      title: 'Cuán grande es Él',
      originalKey: 'G',
      tags: const [],
      content: sampleSong.content,
      referenceUrl: 'https://www.youtube.com/watch?v=abc123',
    );

    testWidgets('se ve en la alabanza y se abre fuera de la app', (tester) async {
      final opened = <Uri>[];
      await pumpApp(
        tester,
        FakeAuthRepository(signedInAs: testUser),
        songs: FakeSongsRepository([withLink, otherSong]),
        openedLinks: opened,
      );
      await openSong(tester, 'Cuán grande es Él');
      expect(find.text('Escuchar referencia · youtube.com'), findsOneWidget);
      await tapOn(tester, find.byKey(const Key('reference_link')));
      expect(opened, [Uri.parse('https://www.youtube.com/watch?v=abc123')]);

      // En el modo escenario no distrae.
      await tapOn(tester, find.byKey(const Key('song_stage')));
      expect(find.byKey(const Key('reference_link')), findsNothing);
    });

    testWidgets('sin enlace no aparece', (tester) async {
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser));
      await openSong(tester, 'Alabad');
      expect(find.byKey(const Key('reference_link')), findsNothing);
    });
  });

  group('Chat del equipo', () {
    Finder badge() => find.byKey(const Key('team_chat_unread'));
    String label(WidgetTester tester) => (tester.widget<Badge>(badge()).label! as Text).data!;

    testWidgets('botón en Inicio con no leídos; abre el chat general y se apaga al leer',
        (tester) async {
      final repo = FakeCommunicationRepository()..unreadTeam = 2;
      final realtime = FakeRealtimeSource();
      repo.seed(const CommentTarget.team(), 'Ensayo general el sábado a las 5');
      await pumpApp(tester, FakeAuthRepository(signedInAs: testUser),
          communication: repo, realtime: realtime);
      expect(label(tester), '2');
      expect(find.byKey(const Key('add_song')), findsNothing, reason: 'solo admin');

      await tapOn(tester, find.byKey(const Key('team_chat')));
      expect(tester.widget<Text>(find.byKey(const Key('chat_subject'))).data, 'Chat del equipo');
      expect(find.text('Ensayo general el sábado a las 5'), findsOneWidget);
      expect(repo.readMarks, contains('team:general'));

      await tester.enterText(fieldByKey('comment_input'), 'Ahí estaré');
      await tester.pump();
      await tester.tap(find.byKey(const Key('comment_send')));
      await tester.pumpAndSettle();
      expect(repo.calls, contains('create:team:general:Ahí estaré'));

      await tapOn(tester, find.byType(BackButton));
      expect(badge(), findsNothing);

      // Llega un mensaje nuevo con el chat cerrado: el aviso vuelve en vivo.
      repo.unreadTeam = 1;
      final live = repo.seed(const CommentTarget.team(), '¿Quién trae el teclado?');
      realtime.emit('comment', {'action': 'created', 'comment': commentJson(live)});
      await tester.pumpAndSettle();
      expect(label(tester), '1');
    });

    testWidgets('un admin ve el chat y el botón de agregar alabanza', (tester) async {
      await pumpApp(tester, FakeAuthRepository(signedInAs: testAdmin));
      expect(find.byKey(const Key('team_chat')), findsOneWidget);
      expect(find.byKey(const Key('add_song')), findsOneWidget);
      expect(
        tester.getCenter(find.byKey(const Key('team_chat'))).dy,
        lessThan(tester.getCenter(find.byKey(const Key('add_song'))).dy),
      );
    });
  });
}
