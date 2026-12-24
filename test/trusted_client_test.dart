import 'package:cala/core/trusted_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Un certificado mal copiado lanzaría aquí.
  test('el certificado incluido se puede leer', () {
    final client = trustedClient();
    addTearDown(client.close);
    expect(client, isNotNull);
  });
}
