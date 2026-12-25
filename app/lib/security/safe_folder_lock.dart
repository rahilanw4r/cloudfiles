import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

enum SafeFolderLockType { pin, pattern }

const List<String> safeFolderSecurityQuestions = [
  'What was the name of your first pet?',
  'What city were you born in?',
  'What was the name of your first school?',
  'What is your favorite book or movie?',
  'What is your childhood nickname?',
];

class SafeFolderLockConfig {
  const SafeFolderLockConfig({
    required this.type,
    required this.secretSalt,
    required this.secretHash,
    required this.useBiometrics,
    required this.securityQuestion,
    required this.answerSalt,
    required this.answerHash,
  });

  final SafeFolderLockType type;
  final String secretSalt;
  final String secretHash;
  final bool useBiometrics;
  final String securityQuestion;
  final String answerSalt;
  final String answerHash;

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'secretSalt': secretSalt,
        'secretHash': secretHash,
        'useBiometrics': useBiometrics,
        'securityQuestion': securityQuestion,
        'answerSalt': answerSalt,
        'answerHash': answerHash,
      };

  static SafeFolderLockConfig? fromJson(Map<String, dynamic> map) {
    final typeName = map['type'] as String?;
    final secretSalt = map['secretSalt'] as String?;
    final secretHash = map['secretHash'] as String?;
    final securityQuestion = map['securityQuestion'] as String?;
    final answerSalt = map['answerSalt'] as String?;
    final answerHash = map['answerHash'] as String?;
    if (typeName == null ||
        secretSalt == null ||
        secretHash == null ||
        securityQuestion == null ||
        answerSalt == null ||
        answerHash == null) {
      return null;
    }
    final type = typeName == SafeFolderLockType.pattern.name
        ? SafeFolderLockType.pattern
        : SafeFolderLockType.pin;
    return SafeFolderLockConfig(
      type: type,
      secretSalt: secretSalt,
      secretHash: secretHash,
      useBiometrics: map['useBiometrics'] == true,
      securityQuestion: securityQuestion,
      answerSalt: answerSalt,
      answerHash: answerHash,
    );
  }
}

class SafeFolderLockStore {
  SafeFolderLockStore([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  static const _storageKey = 'cloudfiles.safe_folder_lock.v1';
  final FlutterSecureStorage _storage;

  static String _randomSalt() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return base64UrlEncode(bytes);
  }

  static String _hash(String salt, String value) {
    return sha256.convert(utf8.encode('$salt:$value')).toString();
  }

  static String _normalizeAnswer(String raw) =>
      raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  Future<SafeFolderLockConfig?> load() async {
    final raw = await _storage.read(key: _storageKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return SafeFolderLockConfig.fromJson(decoded);
    } on Object {
      return null;
    }
  }

  Future<SafeFolderLockConfig> setLock({
    required SafeFolderLockType type,
    required String secret,
    required bool useBiometrics,
    required String securityQuestion,
    required String securityAnswer,
  }) async {
    final secretSalt = _randomSalt();
    final answerSalt = _randomSalt();
    final config = SafeFolderLockConfig(
      type: type,
      secretSalt: secretSalt,
      secretHash: _hash(secretSalt, secret),
      useBiometrics: useBiometrics,
      securityQuestion: securityQuestion,
      answerSalt: answerSalt,
      answerHash: _hash(answerSalt, _normalizeAnswer(securityAnswer)),
    );
    await _storage.write(
      key: _storageKey,
      value: jsonEncode(config.toJson()),
    );
    return config;
  }

  Future<bool> verifySecret(String secret) async {
    final config = await load();
    if (config == null) return false;
    return _hash(config.secretSalt, secret) == config.secretHash;
  }

  Future<bool> verifySecurityAnswer(String answer) async {
    final config = await load();
    if (config == null) return false;
    return _hash(config.answerSalt, _normalizeAnswer(answer)) ==
        config.answerHash;
  }

  Future<SafeFolderLockConfig?> updateBiometrics(bool enabled) async {
    final current = await load();
    if (current == null) return null;
    final updated = SafeFolderLockConfig(
      type: current.type,
      secretSalt: current.secretSalt,
      secretHash: current.secretHash,
      useBiometrics: enabled,
      securityQuestion: current.securityQuestion,
      answerSalt: current.answerSalt,
      answerHash: current.answerHash,
    );
    await _storage.write(
      key: _storageKey,
      value: jsonEncode(updated.toJson()),
    );
    return updated;
  }

  Future<void> clear() async {
    await _storage.delete(key: _storageKey);
  }
}

final safeFolderLockStoreProvider = Provider<SafeFolderLockStore>(
  (ref) => SafeFolderLockStore(),
);

final safeFolderLockConfigProvider =
    FutureProvider<SafeFolderLockConfig?>((ref) async {
  return ref.watch(safeFolderLockStoreProvider).load();
});
