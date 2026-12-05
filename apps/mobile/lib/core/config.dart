import 'package:flutter_riverpod/flutter_riverpod.dart';

/// URL base de la API. Se puede cambiar al compilar:
/// `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1`
const String kApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://idp-san-blas-api.onrender.com/api/v1',
);

final apiBaseUrlProvider = Provider<String>((ref) => kApiBaseUrl);
