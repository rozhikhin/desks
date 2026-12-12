import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persistent session id. Uses `current_user_id` in Release builds and
/// `current_user_id.dev` in Debug/Profile builds.
abstract interface class ISessionStorage {
  /// Stored user id, or null when the key is absent.
  ///
  /// Throws when the read itself fails. Absence is not an error.
  Future<String?> readCurrentUserId();

  /// Sets the session key to [userId].
  Future<void> writeCurrentUserId(String userId);

  /// Removes the session key.
  Future<void> deleteCurrentUserId();
}

/// [FlutterSecureStorage] backed by libsecret / GNOME Keyring.
///
/// Does not fall back to a plain file when the keyring is unavailable.
/// A missing key is null. A failed read, write, or delete propagates.
final class SecureSessionStorage implements ISessionStorage {
  /// [storage] defaults to a keyring-backed [FlutterSecureStorage].
  ///
  /// [isReleaseMode] defaults to [kReleaseMode] and chooses between
  /// [releaseCurrentUserIdKey] and [devCurrentUserIdKey].
  const new({FlutterSecureStorage? storage, bool isReleaseMode = kReleaseMode})
    : _storage = storage ?? const FlutterSecureStorage(),
      _currentUserIdKey = isReleaseMode
          ? releaseCurrentUserIdKey
          : devCurrentUserIdKey;

  /// Key used by installed Release builds.
  static const releaseCurrentUserIdKey = 'current_user_id';

  /// Key used by Debug/Profile/test builds to avoid touching Release data.
  static const devCurrentUserIdKey = 'current_user_id.dev';

  /// Active session key for the current build mode.
  static String get currentUserIdKey =>
      kReleaseMode ? releaseCurrentUserIdKey : devCurrentUserIdKey;

  final FlutterSecureStorage _storage;
  final String _currentUserIdKey;

  @override
  Future<String?> readCurrentUserId() {
    return _storage.read(key: _currentUserIdKey);
  }

  @override
  Future<void> writeCurrentUserId(String userId) {
    return _storage.write(key: _currentUserIdKey, value: userId);
  }

  @override
  Future<void> deleteCurrentUserId() {
    return _storage.delete(key: _currentUserIdKey);
  }
}
