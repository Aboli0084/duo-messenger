import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto_core/crypto_core.dart';
import 'package:test/test.dart';

void main() {
  final engine = DuoCryptoEngine();

  test('E2EE encrypt/decrypt round-trip succeeds and rejects tampered ciphertext', () async {
    final bob = await engine.generateDeviceIdentity();
    final bobPub = await bob.x25519PublicKeyB64();

    final encrypted = await engine.encryptForDevice(
      plaintext: Uint8List.fromList(utf8.encode('سلام عزیزم — private E2EE test')),
      recipientX25519PubB64: bobPub,
      associatedData: 'rel-123:msg-1',
    );

    final decrypted = await engine.decryptFromSender(
      payload: encrypted,
      recipientX25519KeyPair: bob.x25519KeyPair,
      associatedData: 'rel-123:msg-1',
    );
    expect(utf8.decode(decrypted), equals('سلام عزیزم — private E2EE test'));

    // Tampered associated data must fail authentication
    expect(
      () => engine.decryptFromSender(
        payload: encrypted,
        recipientX25519KeyPair: bob.x25519KeyPair,
        associatedData: 'rel-123:tampered',
      ),
      throwsA(anything),
    );
  });

  test('Argon2id backup encryption verifies integrity and rejects wrong recovery secret', () async {
    final raw = Uint8List.fromList(utf8.encode('{"messages":[{"id":"m1","text":"hi"}]}'));
    final blob = await engine.encryptBackup(
      snapshotBytes: raw,
      recoverySecret: 'correct-horse-battery-staple-2026',
    );

    final restored = await engine.decryptBackup(
      blob: blob,
      recoverySecret: 'correct-horse-battery-staple-2026',
    );
    expect(utf8.decode(restored), equals('{"messages":[{"id":"m1","text":"hi"}]}'));

    expect(
      () => engine.decryptBackup(blob: blob, recoverySecret: 'wrong-secret'),
      throwsA(anything),
    );
  });
}
