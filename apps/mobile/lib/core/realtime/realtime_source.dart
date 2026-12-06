import 'dart:convert';

import 'package:dio/dio.dart';

import 'sse.dart';

/// Abre una conexión de eventos en vivo. El flujo termina (o falla) cuando se corta.
abstract class RealtimeSource {
  Stream<RealtimeEvent> connect();
}

class HttpRealtimeSource implements RealtimeSource {
  HttpRealtimeSource(this._dio);

  final Dio _dio;

  /// El servidor manda `ping` cada 25 s: si pasa un minuto sin datos, la conexión está muerta.
  static const silenceTimeout = Duration(seconds: 60);

  @override
  Stream<RealtimeEvent> connect() async* {
    final response = await _dio.get<ResponseBody>(
      '/stream',
      options: Options(
        responseType: ResponseType.stream,
        receiveTimeout: silenceTimeout,
        headers: {'Accept': 'text/event-stream'},
      ),
    );
    final lines = response.data!.stream
        .cast<List<int>>()
        .transform(utf8.decoder)
        .transform(const LineSplitter());
    yield* parseSse(lines);
  }
}
