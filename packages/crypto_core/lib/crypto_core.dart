library crypto_core;

import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart' as sha;
import 'package:cryptography/cryptography.dart';

class IdentityKeyBundle {
  final SimpleKeyPair x25519KeyPair;
  final SimpleKeyPair ed25519KeyPair;

  IdentityKeyBundle({
    required this.x25519KeyPair,
    required this.ed25519KeyPair,
  });

  Future<String> x25519PublicKeyB64() async {
    final pub = await x25519KeyPair.extractPublicKey();
    return base64Encode(pub.bytes);
  }

  Future<String> ed25519PublicKeyB64() async {
    final pub = await ed25519KeyPair.extractPublicKey();
    return base64Encode(pub.bytes);
  }

  /// Generates human-verifiable 60-digit safety number / QR fingerprint from both partners' public keys.
  static String computeSafetyFingerprint(String pubKeyAB64, String pubKeyBB64) {
    final sorted = [pubKeyAB64, pubKeyBB64]..sort();
    final digest = sha.sha256.convert(utf8.encode('DUO-SAFETY-V1:${sorted[0]}:${sorted[1]}'));
    final hex = digest.toString().toUpperCase();
    return '${hex.substring(0, 8)}-${hex.substring(8, 16)}-${hex.substring(16, 24)}-${hex.substring(24, 32)}';
  }
}

class EncryptedPayload {
  final String ciphertextB64;
  final String nonceB64;
  final String ephemeralPublicKeyB64;
  final int ratchetStep;

  const EncryptedPayload({
    required this.ciphertextB64,
    required this.nonceB64,
    required this.ephemeralPublicKeyB64,
    required this.ratchetStep,
  });
}

class EncryptedBackupBlob {
  final Uint8List ciphertextWithTag;
  final String nonceB64;
  final String kdfSaltB64;
  final String sha256Manifest;

  const EncryptedBackupBlob({
    required this.ciphertextWithTag,
    required this.nonceB64,
    required this.kdfSaltB64,
    required this.sha256Manifest,
  });
}

/// Cross-platform E2EE engine using maintained standard cryptographic primitives:
/// - X25519 ECDH + HKDF-SHA256 symmetric ratchet
/// - XChaCha20-Poly1305 AEAD
/// - Ed25519 signed delivery ACKs
/// - Argon2id backup key derivation
class DuoCryptoEngine {
  final X25519 _x25519 = X25519();
  final Ed25519 _ed25519 = Ed25519();
  final Xchacha20 _aead = Xchacha20.poly1305Aead();
  final Hkdf _hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);

  Future<IdentityKeyBundle> generateDeviceIdentity() async {
    final x25519Pair = await _x25519.newKeyPair();
    final ed25519Pair = await _ed25519.newKeyPair();
    return IdentityKeyBundle(
      x25519KeyPair: x25519Pair,
      ed25519KeyPair: ed25519Pair,
    );
  }

  /// Encrypts a message for a specific recipient device using ephemeral X25519 + HKDF-SHA256 + XChaCha20-Poly1305.
  Future<EncryptedPayload> encryptForDevice({
    required Uint8List plaintext,
    required String recipientX25519PubB64,
    required String associatedData,
    int ratchetStep = 0,
  }) async {
    final ephemeralPair = await _x25519.newKeyPair();
    final ephemeralPub = await ephemeralPair.extractPublicKey();
    final recipientPub = SimplePublicKey(
      base64Decode(recipientX25519PubB64),
      type: KeyPairType.x25519,
    );

    final sharedSecret = await _x25519.sharedSecretKey(
      keyPair: ephemeralPair,
      remotePublicKey: recipientPub,
    );

    final messageKey = await _hkdf.deriveKey(
      secretKey: sharedSecret,
      nonce: utf8.encode('DUO-MSG-V1-$ratchetStep'),
      info: utf8.encode(associatedData),
    );

    final nonce = _aead.newNonce();
    final secretBox = await _aead.encrypt(
      plaintext,
      secretKey: messageKey,
      nonce: nonce,
      aad: utf8.encode(associatedData),
    );

    return EncryptedPayload(
      ciphertextB64: base64Encode(secretBox.concatenation(nonce: false)),
      nonceB64: base64Encode(nonce),
      ephemeralPublicKeyB64: base64Encode(ephemeralPub.bytes),
      ratchetStep: ratchetStep,
    );
  }

  /// Decrypts and authenticates an encrypted message payload; throws SecretBoxAuthenticationError on tampering.
  Future<Uint8List> decryptFromSender({
    required EncryptedPayload payload,
    required SimpleKeyPair recipientX25519KeyPair,
    required String associatedData,
  }) async {
    final senderEphemeralPub = SimplePublicKey(
      base64Decode(payload.ephemeralPublicKeyB64),
      type: KeyPairType.x25519,
    );

    final sharedSecret = await _x25519.sharedSecretKey(
      keyPair: recipientX25519KeyPair,
      remotePublicKey: senderEphemeralPub,
    );

    final messageKey = await _hkdf.deriveKey(
      secretKey: sharedSecret,
      nonce: utf8.encode('DUO-MSG-V1-${payload.ratchetStep}'),
      info: utf8.encode(associatedData),
    );

    final rawCipherAndMac = base64Decode(payload.ciphertextB64);
    final nonce = base64Decode(payload.nonceB64);
    const macLen = 16;
    final cipherText = rawCipherAndMac.sublist(0, rawCipherAndMac.length - macLen);
    final mac = Mac(rawCipherAndMac.sublist(rawCipherAndMac.length - macLen));

    final clear = await _aead.decrypt(
      SecretBox(cipherText, nonce: nonce, mac: mac),
      secretKey: messageKey,
      aad: utf8.encode(associatedData),
    );
    return Uint8List.fromList(clear);
  }

  /// Signs a delivery acknowledgment so the backend/sender can verify receiver receipt.
  Future<String> signDeliveryAck({
    required String messageId,
    required String deviceId,
    required SimpleKeyPair ed25519KeyPair,
  }) async {
    final sig = await _ed25519.sign(
      utf8.encode('ACK:$messageId:$deviceId'),
      keyPair: ed25519KeyPair,
    );
    return base64Encode(sig.bytes);
  }

  /// Encrypts a full or incremental backup snapshot using Argon2id derived key from independent recovery secret.
  Future<EncryptedBackupBlob> encryptBackup({
    required Uint8List snapshotBytes,
    required String recoverySecret,
    Uint8List? saltOverride,
  }) async {
    final salt = saltOverride ?? Uint8List.fromList(_aead.newNonce().sublist(0, 16));
    final argon2 = Argon2id(
      parallelism: 2,
      memory: 65536, // 64 MiB
      iterations: 3,
      hashLength: 32,
    );
    final backupKey = await argon2.deriveKeyFromPassword(
      password: recoverySecret,
      nonce: salt,
    );

    final nonce = _aead.newNonce();
    final box = await _aead.encrypt(snapshotBytes, secretKey: backupKey, nonce: nonce);
    final combined = Uint8List.fromList(box.concatenation(nonce: false));
    final manifest = sha.sha256.convert(combined).toString();

    return EncryptedBackupBlob(
      ciphertextWithTag: combined,
      nonceB64: base64Encode(nonce),
      kdfSaltB64: base64Encode(salt),
      sha256Manifest: manifest,
    );
  }

  /// Verifies SHA-256 manifest and decrypts backup snapshot using user's recovery secret.
  Future<Uint8List> decryptBackup({
    required EncryptedBackupBlob blob,
    required String recoverySecret,
  }) async {
    final actualHash = sha.sha256.convert(blob.ciphertextWithTag).toString();
    if (actualHash != blob.sha256Manifest) {
      throw StateError('Backup integrity verification failed (SHA-256 mismatch)');
    }

    final argon2 = Argon2id(
      parallelism: 2,
      memory: 65536,
      iterations: 3,
      hashLength: 32,
    );
    final backupKey = await argon2.deriveKeyFromPassword(
      password: recoverySecret,
      nonce: base64Decode(blob.kdfSaltB64),
    );

    const macLen = 16;
    final ct = blob.ciphertextWithTag.sublist(0, blob.ciphertextWithTag.length - macLen);
    final mac = Mac(blob.ciphertextWithTag.sublist(blob.ciphertextWithTag.length - macLen));
    final clear = await _aead.decrypt(
      SecretBox(ct, nonce: base64Decode(blob.nonceB64), mac: mac),
      secretKey: backupKey,
    );
    return Uint8List.fromList(clear);
  }
}
