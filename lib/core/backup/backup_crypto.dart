import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

class BackupCrypto {
  static const magic = 'PCBK1';

  static Future<String> encryptJson(String json, String password) async {
    final salt = _randomBytes(16);
    final key = await _key(password, salt);
    final algorithm = AesGcm.with256bits();
    final nonce = algorithm.newNonce();
    final box = await algorithm.encrypt(
      utf8.encode(json),
      secretKey: key,
      nonce: nonce,
    );
    return [
      magic,
      base64Encode(salt),
      base64Encode(box.nonce),
      base64Encode(box.mac.bytes),
      base64Encode(box.cipherText),
    ].join('.');
  }

  static Future<String> decryptJson(String payload, String password) async {
    final parts = payload.trim().split('.');
    if (parts.length != 5 || parts[0] != magic) {
      throw const FormatException('Unrecognized backup');
    }
    final salt = base64Decode(parts[1]);
    final nonce = base64Decode(parts[2]);
    final mac = Mac(base64Decode(parts[3]));
    final cipherText = base64Decode(parts[4]);
    final key = await _key(password, salt);
    final algorithm = AesGcm.with256bits();
    final clear = await algorithm.decrypt(
      SecretBox(cipherText, nonce: nonce, mac: mac),
      secretKey: key,
    );
    return utf8.decode(clear);
  }

  static Future<SecretKey> _key(String password, List<int> salt) {
    final kdf = Pbkdf2.hmacSha256(iterations: 120000, bits: 256);
    return kdf.deriveKeyFromPassword(password: password, nonce: salt);
  }

  static Uint8List _randomBytes(int length) {
    final random = Random.secure();
    return Uint8List.fromList(List<int>.generate(length, (_) => random.nextInt(256)));
  }
}
