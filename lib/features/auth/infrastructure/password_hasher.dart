import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

/// Runs CPU-intensive hashing/verification outside the calling isolate.
typedef IsolateRunner = Future<R> Function<R>(
  FutureOr<R> Function() computation,
);

const _algorithm = 'pbkdf2_sha256';
const _iterations = 100000;
const _maxVerifyIterations = 1000000;
const _saltLength = 16;
const _hashLength = 32;
const _hashBits = 256;

final _standardBase64 = RegExp(r'^[A-Za-z0-9+/]*={0,2}$');

/// PBKDF2-HMAC-SHA256 passwords as
/// `pbkdf2_sha256$100000$<salt_base64>$<hash_base64>`.
///
/// Derivation and verification run outside the calling isolate. The salt is
/// 16 bytes from `Random.secure()`. Base64 is RFC 4648 with padding. Digest
/// comparison walks every byte and does not return on the first mismatch.
final class PasswordHasher {
  /// Stateless hasher. Safe to share.
  const new({this.isolateRunner = Isolate.run});

  /// Maximum iteration count accepted by [verify] to prevent CPU/queue DoS
  /// from a corrupted or tampered hash string in local storage.
  static const int maxVerifyIterations = _maxVerifyIterations;

  /// Runner used to offload PBKDF2 work outside the calling isolate.
  final IsolateRunner isolateRunner;

  /// Hashes [password] as given, with no `trim()`.
  Future<String> hashPassword(String password) {
    return isolateRunner(() => _computeHash(password));
  }

  /// True when [password] matches [storedHash].
  ///
  /// A broken string (not four `$` fields, algorithm other than
  /// `pbkdf2_sha256`, iterations `< 1` or `>` [maxVerifyIterations], or
  /// non-canonical base64) yields false without spawning an isolate.
  Future<bool> verify({required String password, required String storedHash}) {
    final parsed = _tryParseStoredHash(storedHash);
    if (parsed == null) {
      return Future<bool>.syncValue(false);
    }
    final salt = List<int>.from(parsed.salt);
    final expectedHash = List<int>.from(parsed.hash);
    final iterations = parsed.iterations;
    return isolateRunner(
      () => _computeVerify(
        password: password,
        salt: salt,
        iterations: iterations,
        expectedHash: expectedHash,
      ),
    );
  }

  static Future<String> _computeHash(String password) async {
    final salt = _randomSalt();
    final hash = await _deriveKey(
      password: password,
      salt: salt,
      iterations: _iterations,
    );
    return _encodeStoredHash(salt: salt, hash: hash);
  }

  static Future<bool> _computeVerify({
    required String password,
    required List<int> salt,
    required int iterations,
    required List<int> expectedHash,
  }) async {
    final actual = await _deriveKey(
      password: password,
      salt: salt,
      iterations: iterations,
    );
    return _constantTimeEquals(actual, expectedHash);
  }
}

final class _StoredPasswordHash {
  const new({required this.iterations, required this.salt, required this.hash});

  final int iterations;
  final List<int> salt;
  final List<int> hash;
}

List<int> _randomSalt() {
  final random = Random.secure();
  return List<int>.generate(_saltLength, (_) => random.nextInt(256));
}

Future<List<int>> _deriveKey({
  required String password,
  required List<int> salt,
  required int iterations,
}) async {
  final algorithm = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: iterations,
    bits: _hashBits,
  );
  final key = await algorithm.deriveKeyFromPassword(
    password: password,
    nonce: salt,
  );
  return await key.extractBytes();
}

String _encodeStoredHash({required List<int> salt, required List<int> hash}) {
  return '$_algorithm\$$_iterations\$${base64.encode(salt)}\$'
      '${base64.encode(hash)}';
}

_StoredPasswordHash? _tryParseStoredHash(String storedHash) {
  final parts = storedHash.split(r'$');
  if (parts.length != 4 || parts[0] != _algorithm) {
    return null;
  }
  final iterations = int.tryParse(parts[1]);
  if (iterations == null ||
      iterations <= 0 ||
      iterations > _maxVerifyIterations) {
    return null;
  }
  final salt = _decodeStandardBase64(parts[2]);
  final hash = _decodeStandardBase64(parts[3]);
  if (salt == null || hash == null) {
    return null;
  }
  if (salt.length != _saltLength || hash.length != _hashLength) {
    return null;
  }
  return _StoredPasswordHash(iterations: iterations, salt: salt, hash: hash);
}

List<int>? _decodeStandardBase64(String value) {
  if (value.isEmpty || value.length % 4 != 0) {
    return null;
  }
  if (!_standardBase64.hasMatch(value)) {
    return null;
  }
  try {
    return base64.decode(value);
  } on FormatException {
    return null;
  }
}

bool _constantTimeEquals(List<int> left, List<int> right) {
  if (left.length != right.length) {
    return false;
  }
  var diff = 0;
  for (var i = 0; i < left.length; i++) {
    diff |= left[i] ^ right[i];
  }
  return diff == 0;
}
