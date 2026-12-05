import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import 'song.dart';

/// Biblioteca de alabanzas en la API. Todas lanzan [ApiException] con mensaje en español.
abstract class SongsRepository {
  Future<List<SongSummary>> list([SongQuery query = const SongQuery()]);
  Future<Song> get(String id);
  Future<Song> create(SongInput input);
  Future<Song> update(String id, SongInput input);
  Future<void> delete(String id);
}

class HttpSongsRepository implements SongsRepository {
  HttpSongsRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<SongSummary>> list([SongQuery query = const SongQuery()]) async {
    final params = <String, String>{
      if (query.q.trim().isNotEmpty) 'q': query.q.trim(),
      if (query.tag != null) 'tag': query.tag!,
      if (query.key != null) 'key': query.key!,
    };
    final data = await _call(() => _dio.get('/songs', queryParameters: params));
    return [
      for (final s in data as List) SongSummary.fromJson(Map<String, dynamic>.from(s as Map))
    ];
  }

  @override
  Future<Song> get(String id) async => _song(await _call(() => _dio.get('/songs/$id')));

  @override
  Future<Song> create(SongInput input) async =>
      _song(await _call(() => _dio.post('/songs', data: input.toJson())));

  @override
  Future<Song> update(String id, SongInput input) async =>
      _song(await _call(() => _dio.patch('/songs/$id', data: input.toJson(forUpdate: true))));

  @override
  Future<void> delete(String id) => _call(() => _dio.delete('/songs/$id'));

  Song _song(Object? data) => Song.fromJson(Map<String, dynamic>.from(data as Map));

  Future<Object?> _call(Future<Response<dynamic>> Function() request) async {
    try {
      return (await request()).data;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
