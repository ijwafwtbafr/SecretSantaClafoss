import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:pointycastle/export.dart';

class CryptoService {
  static Uint8List _deriveKey(String keyBase64) {
    final raw = base64Decode(keyBase64);
    final digest = sha256.convert(raw).bytes;
    return Uint8List.fromList(digest);
  }

  /// AES-256-GCM encrypt. Output: base64(iv || ciphertext || tag)
  static String encryptAes(String plaintext, String keyBase64) {
    final key = _deriveKey(keyBase64);
    final iv = _randomBytes(12);
    final gcm = GCMBlockCipher(AESEngine())
      ..init(true, AEADParameters(KeyParameter(key), 128, iv, Uint8List(0)));
    final input = Uint8List.fromList(utf8.encode(plaintext));
    final out = gcm.process(input);
    final combined = Uint8List(iv.length + out.length)
      ..setAll(0, iv)
      ..setAll(iv.length, out);
    return base64Encode(combined);
  }

  /// AES-256-GCM decrypt. Input: base64(iv || ciphertext || tag)
  static String decryptAes(String cipherBase64, String keyBase64) {
    final key = _deriveKey(keyBase64);
    final combined = base64Decode(cipherBase64);
    final iv = combined.sublist(0, 12);
    final ct = combined.sublist(12);
    final gcm = GCMBlockCipher(AESEngine())
      ..init(false, AEADParameters(KeyParameter(key), 128, iv, Uint8List(0)));
    final out = gcm.process(ct);
    return utf8.decode(out);
  }

  static Uint8List _randomBytes(int n) {
    final rnd = Random.secure();
    final b = Uint8List(n);
    for (var i = 0; i < n; i++) {
      b[i] = rnd.nextInt(256);
    }
    return b;
  }

  static String randomKeyBase64() {
    final rnd = Random.secure();
    final b = Uint8List(32);
    for (var i = 0; i < 32; i++) {
      b[i] = rnd.nextInt(256);
    }
    return base64Encode(b);
  }
}