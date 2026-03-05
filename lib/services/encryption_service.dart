import 'dart:convert';
import 'dart:typed_data';
import 'package:encrypt/encrypt.dart';
import 'package:crypto/crypto.dart';

class EncryptionService {
  static Key _deriveKey(String password) {
    if (password.isEmpty) {
      password = 'default_setupsync_master_key_v1';
    }
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return Key(Uint8List.fromList(digest.bytes));
  }

  static String encryptString(String plainText, String password) {
    final key = _deriveKey(password);
    final iv = IV.fromSecureRandom(16);
    final encrypter = Encrypter(AES(key, mode: AESMode.cbc));
    
    final encrypted = encrypter.encrypt(plainText, iv: iv);
    
    final combinedBytes = [...iv.bytes, ...encrypted.bytes];
    return base64Encode(combinedBytes);
  }

  static String decryptString(String base64Combined, String password) {
    final key = _deriveKey(password);
    final combinedBytes = base64Decode(base64Combined);
    
    final ivBytes = Uint8List.fromList(combinedBytes.sublist(0, 16));
    final iv = IV(ivBytes);
    
    final cipherBytes = Uint8List.fromList(combinedBytes.sublist(16));
    final encrypted = Encrypted(cipherBytes);
    
    final encrypter = Encrypter(AES(key, mode: AESMode.cbc));
    return encrypter.decrypt(encrypted, iv: iv);
  }
}
