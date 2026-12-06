import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('el logo está incluido en la app', () async {
    final data = await rootBundle.load('assets/branding/logo_idp.png');
    // Firma PNG: 0x89 'P' 'N' 'G'
    expect(data.buffer.asUint8List(0, 4), [0x89, 0x50, 0x4E, 0x47]);
  });
}
