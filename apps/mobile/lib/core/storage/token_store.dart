import 'session_storage.dart';

/// Tokens de la sesión en memoria, respaldados en [SessionStorage].
class TokenStore {
  TokenStore(this._storage);

  final SessionStorage _storage;
  static const _accessKey = 'access_token';
  static const _refreshKey = 'refresh_token';

  String? _access;
  String? _refresh;
  bool _loaded = false;

  String? get accessToken => _access;
  String? get refreshToken => _refresh;
  bool get hasSession => _refresh != null;

  Future<void> load() async {
    if (_loaded) return;
    _access = await _storage.read(_accessKey);
    _refresh = await _storage.read(_refreshKey);
    _loaded = true;
  }

  Future<void> save(String access, String refresh) async {
    _access = access;
    _refresh = refresh;
    _loaded = true;
    await _storage.write(_accessKey, access);
    await _storage.write(_refreshKey, refresh);
  }

  Future<void> clear() async {
    _access = null;
    _refresh = null;
    _loaded = true;
    await _storage.delete(_accessKey);
    await _storage.delete(_refreshKey);
  }
}
