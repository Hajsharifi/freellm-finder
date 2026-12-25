import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

/// Passphrase-encrypted backup envelope.
///
/// The plain backup document (history, custom providers and — only in this
/// form — the API keys) is encrypted with AES-256-GCM under a key derived
/// from the user's passphrase with PBKDF2-HMAC-SHA256. The envelope is plain
/// JSON so it can be stored anywhere; without the passphrase it reveals
/// nothing but the fact that it is a FreeLLM Finder backup.
class EncryptedBackup {
  static const String formatName = 'freellm-finder-encrypted-backup';
  static const int formatVersion = 1;

  /// PBKDF2 work factor. High enough to slow guessing, low enough that a
  /// phone derives the key in about a second.
  static const int iterations = 210000;

  static const int minPassphraseLength = 8;

  /// Whether [json] is an encrypted backup envelope.
  static bool isEncryptedBackup(String json) {
    try {
      final decoded = jsonDecode(json);
      return decoded is Map<String, dynamic> && decoded['format'] == formatName;
    } catch (_) {
      return false;
    }
  }

  /// Encrypts [plainJson] under [passphrase] and returns the envelope JSON.
  static Future<String> encrypt(String plainJson, String passphrase) async {
    _checkPassphrase(passphrase);
    final random = Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    final nonce = List<int>.generate(12, (_) => random.nextInt(256));
    final key = await _deriveKey(passphrase, salt, iterations);
    final box = await AesGcm.with256bits().encrypt(
      utf8.encode(plainJson),
      secretKey: key,
      nonce: nonce,
    );
    return const JsonEncoder.withIndent('  ').convert(<String, dynamic>{
      'format': formatName,
      'version': formatVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'kdf': <String, dynamic>{
        'name': 'PBKDF2-HMAC-SHA256',
        'iterations': iterations,
        'salt': base64Encode(salt),
      },
      'cipher': <String, dynamic>{
        'name': 'AES-256-GCM',
        'nonce': base64Encode(box.nonce),
      },
      // Ciphertext and authentication tag travel together.
      'ciphertext': base64Encode(<int>[...box.cipherText, ...box.mac.bytes]),
    });
  }

  /// Decrypts an envelope produced by [encrypt].
  ///
  /// Throws a [FormatException] for a malformed envelope or a wrong
  /// passphrase; the two are deliberately indistinguishable to the caller
  /// beyond the message, and neither leaks any key material.
  static Future<String> decrypt(String envelopeJson, String passphrase) async {
    _checkPassphrase(passphrase);
    final Object? decoded;
    try {
      decoded = jsonDecode(envelopeJson);
    } catch (_) {
      throw const FormatException('Invalid encrypted backup');
    }
    if (decoded is! Map<String, dynamic> || decoded['format'] != formatName) {
      throw const FormatException('Invalid encrypted backup');
    }
    try {
      final kdf = decoded['kdf'] as Map<String, dynamic>;
      final cipher = decoded['cipher'] as Map<String, dynamic>;
      final salt = base64Decode(kdf['salt'] as String);
      final nonce = base64Decode(cipher['nonce'] as String);
      final sealed = base64Decode(decoded['ciphertext'] as String);
      if (sealed.length <= 16) {
        throw const FormatException('Invalid encrypted backup');
      }
      final key = await _deriveKey(
        passphrase,
        salt,
        (kdf['iterations'] as num).toInt(),
      );
      final clear = await AesGcm.with256bits().decrypt(
        SecretBox(
          sealed.sublist(0, sealed.length - 16),
          nonce: nonce,
          mac: Mac(sealed.sublist(sealed.length - 16)),
        ),
        secretKey: key,
      );
      return utf8.decode(clear);
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('Wrong passphrase or damaged backup');
    }
  }

  static Future<SecretKey> _deriveKey(
    String passphrase,
    List<int> salt,
    int rounds,
  ) {
    return Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: rounds,
      bits: 256,
    ).deriveKey(
      secretKey: SecretKey(utf8.encode(passphrase)),
      nonce: salt,
    );
  }

  static void _checkPassphrase(String passphrase) {
    if (passphrase.length < minPassphraseLength) {
      throw const FormatException('Passphrase is too short');
    }
  }
}
