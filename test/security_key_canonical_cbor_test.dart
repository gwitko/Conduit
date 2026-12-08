import 'package:conduit/features/terminal/data/openssh_security_key_signer.dart';
import 'package:fido2/fido2_client.dart';
import 'package:flutter_test/flutter_test.dart';

String _hex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

void main() {
  test('getAssertion allow list uses canonical CBOR key order (#157)', () {
    final request = GetAssertionRequest(
      rpId: 'ssh:',
      clientDataHash: List.filled(32, 0xaa),
      allowList: [
        CanonicalCredentialDescriptor(const [1, 2, 3]),
      ],
      options: const {'up': true},
    );
    final encoded = _hex(request.encode());
    // 0x81 array(1), 0xa2 map(2), "id": bytes(3), "type": "public-key".
    expect(
      encoded,
      contains(
        '81a2626964430102036474797065'
        '6a7075626c69632d6b6579',
      ),
    );
  });
}
