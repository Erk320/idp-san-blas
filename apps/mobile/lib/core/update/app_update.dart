import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Versión instalada. `release.yml` la fija al compilar (`--dart-define=APP_VERSION=1.2.0`);
/// queda vacía en las compilaciones de prueba, que así no buscan actualizaciones.
const String kAppVersion = String.fromEnvironment('APP_VERSION');

/// Último release publicado del repositorio (público, sin token).
const String kLatestReleaseUrl =
    'https://api.github.com/repos/Erk320/idp-san-blas/releases/latest';

/// Un release publicado en GitHub: su versión y dónde descargar el APK.
class AppRelease {
  const AppRelease({required this.version, required this.downloadUrl});

  /// Sin la "v" del tag: `1.2.0`.
  final String version;
  final Uri downloadUrl;

  /// Lee la respuesta de la API de GitHub. Prefiere el APK adjunto; si no hay,
  /// la página del release. Devuelve null si falta lo necesario.
  static AppRelease? fromGithub(Map<String, dynamic> json) {
    final tag = json['tag_name'];
    if (tag is! String || parseVersion(tag) == null) return null;
    String? url;
    final assets = json['assets'];
    if (assets is List) {
      for (final asset in assets) {
        if (asset is Map &&
            '${asset['name']}'.toLowerCase().endsWith('.apk') &&
            asset['browser_download_url'] is String) {
          url = asset['browser_download_url'] as String;
          break;
        }
      }
    }
    url ??= json['html_url'] is String ? json['html_url'] as String : null;
    final uri = url == null ? null : Uri.tryParse(url);
    if (uri == null || !uri.isScheme('https')) return null;
    return AppRelease(version: tag.replaceFirst(RegExp('^[vV]'), ''), downloadUrl: uri);
  }
}

/// `v1.2.3` o `1.2.3` → [1, 2, 3]. Null si no es una versión válida.
List<int>? parseVersion(String text) {
  final match = RegExp(r'^[vV]?(\d+)\.(\d+)\.(\d+)$').firstMatch(text.trim());
  if (match == null) return null;
  return [for (var i = 1; i <= 3; i++) int.parse(match.group(i)!)];
}

/// True si [candidate] es una versión posterior a [current].
bool isNewerVersion(String candidate, String current) {
  final a = parseVersion(candidate);
  final b = parseVersion(current);
  if (a == null || b == null) return false;
  for (var i = 0; i < 3; i++) {
    if (a[i] != b[i]) return a[i] > b[i];
  }
  return false;
}

/// De dónde se obtiene el último release. Las pruebas lo reemplazan.
abstract class ReleaseSource {
  Future<AppRelease?> latest();
}

class GithubReleaseSource implements ReleaseSource {
  GithubReleaseSource([Dio? dio])
      : _dio = dio ??
            Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 10),
              headers: {'Accept': 'application/vnd.github+json'},
            ));

  final Dio _dio;

  @override
  Future<AppRelease?> latest() async {
    final response = await _dio.get<Map<String, dynamic>>(kLatestReleaseUrl);
    final data = response.data;
    return data == null ? null : AppRelease.fromGithub(data);
  }
}

final appVersionProvider = Provider<String>((ref) => kAppVersion);

final releaseSourceProvider = Provider<ReleaseSource>((ref) => GithubReleaseSource());

/// El release más nuevo que el instalado, o null. Se consulta una vez por arranque;
/// sin conexión o si GitHub falla, simplemente no avisa.
final availableUpdateProvider = FutureProvider<AppRelease?>((ref) async {
  final current = ref.watch(appVersionProvider);
  if (parseVersion(current) == null) return null;
  try {
    final latest = await ref.watch(releaseSourceProvider).latest();
    if (latest != null && isNewerVersion(latest.version, current)) return latest;
  } catch (_) {
    // Sin conexión o límite de la API: se vuelve a intentar en el próximo arranque.
  }
  return null;
});

/// "Más tarde": oculta el aviso hasta el próximo arranque.
final updateDismissedProvider = StateProvider<bool>((ref) => false);
