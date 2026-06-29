import 'dart:convert';
import 'dart:math';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';

class EncryptionUtil {
  static final EncryptionUtil _instance = EncryptionUtil._internal();
  factory EncryptionUtil() => _instance;
  EncryptionUtil._internal();
  static EncryptionUtil get instance => _instance;

  enc.Encrypter? _encrypter;
  enc.IV? _iv;

  bool get isInitialized => _encrypter != null && _iv != null;

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();

    String? keyB64 = prefs.getString(AppConstants.prefEncryptionKey);//loaded into RAM every time app starts
    String? ivB64  = prefs.getString(AppConstants.prefEncryptionIv);

    if (keyB64 == null || ivB64 == null) {
      final keyBytes = _generateRandomBytes(32);//key generated once on first app launch using Random.secure()
      final ivBytes  = _generateRandomBytes(16);

      keyB64 = base64Encode(keyBytes);
      ivB64  = base64Encode(ivBytes);

      await prefs.setString(AppConstants.prefEncryptionKey, keyB64);
      await prefs.setString(AppConstants.prefEncryptionIv, ivB64);
    }

    final key = enc.Key(base64Decode(keyB64));
    _iv = enc.IV(base64Decode(ivB64));
    _encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));
  }

  String encrypt(String plaintext) {
    _assertInitialized();
    try {
      final encrypted = _encrypter!.encrypt(plaintext, iv: _iv!);
      return encrypted.base64;
    } catch (e) {
      return 'ENC_ERROR:${base64Encode(plaintext.codeUnits)}';
    }
  }

  String decrypt(String ciphertext) {
    _assertInitialized();
    if (ciphertext.startsWith('ENC_ERROR:')) {
      final bytes = base64Decode(ciphertext.substring(10));
      return String.fromCharCodes(bytes);
    }
    try {
      return _encrypter!.decrypt64(ciphertext, iv: _iv!);
    } catch (e) {
      return '[Decryption Error]';
    }
  }

  List<int> _generateRandomBytes(int length) {
    final random = Random.secure();
    return List<int>.generate(length, (_) => random.nextInt(256));
  }

  void _assertInitialized() {
    if (!isInitialized) {
      throw StateError('EncryptionUtil not initialized.');
    }
  }
}