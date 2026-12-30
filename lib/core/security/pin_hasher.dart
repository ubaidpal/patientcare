import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

class PinHasher {
  static Future<String> hash(String pin) async {
    final salt = _randomBytes(16);
    final key = await _derive(pin, salt);
    final bytes = await key.extractBytes();
    return 'v1:${base64Encode(salt)}:${base64Encode(bytes)}';
  }

  static Future<bool> verify(String pin, String stored) async {
    final parts = stored.split(':');
    if (parts.length != 3 || parts[0] != 'v1') return false;
    final salt = base64Decode(parts[1]);
    final expected = base64Decode(parts[2]);
    final key = await _derive(pin, salt);
    final actual = await key.extractBytes();
    if (actual.length != expected.length) return false;
    var diff = 0;
    for (var i = 0; i < actual.length; i++) {
      diff |= actual[i] ^ expected[i];
    }
    return diff == 0;
  }

  static Future<SecretKey> _derive(String pin, List<int> salt) {
    final kdf = Pbkdf2.hmacSha256(iterations: 80000, bits: 256);
    return kdf.deriveKeyFromPassword(password: pin, nonce: salt);
  }

  static Uint8List _randomBytes(int length) {
    final random = Random.secure();
    return Uint8List.fromList(List<int>.generate(length, (_) => random.nextInt(256)));
  }
}
