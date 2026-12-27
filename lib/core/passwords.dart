import 'dart:convert';
import 'dart:math';
import 'package:cryptography/cryptography.dart';

class Passwords {
  static final _kdf = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 600000,
    bits: 256,
  );

  static List<int> randomBytes(int length) {
    final random = Random.secure();
    return List.generate(length, (_) => random.nextInt(256));
  }

  static Future<List<int>> _derive(String password, List<int> salt) async {
    final key = await _kdf.deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: salt,
    );
    return key.extractBytes();
  }

  static Future<String> hash(String password) async {
    final salt = randomBytes(16);
    final digest = await _derive(password, salt);
    return 'pbkdf2-sha256:600000:${base64Encode(salt)}:${base64Encode(digest)}';
  }

  static Future<bool> verify(String password, String encoded) async {
    try {
      final parts = encoded.split(':');
      if (parts.length != 4 || parts[0] != 'pbkdf2-sha256' ||
          parts[1] != '600000') {
        return false;
      }
      final expected = base64Decode(parts[3]);
      final actual = await _derive(password, base64Decode(parts[2]));
      if (actual.length != expected.length) return false;
      var difference = 0;
      for (var i = 0; i < actual.length; i++) {
        difference |= actual[i] ^ expected[i];
      }
      return difference == 0;
    } on FormatException {
      return false;
    }
  }

  static String newToken() => base64UrlEncode(randomBytes(32));

  static Future<String> tokenHash(String token) async =>
      base64Encode((await Sha256().hash(utf8.encode(token))).bytes);
}
