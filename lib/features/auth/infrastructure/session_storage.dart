import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persistent session id. The only key is `current_user_id`.
abstract interface class ISessionStorage {
  /// Stored user id, or null when the key is absent.
  ///
  /// Throws when the read itself fails. Absence is not an error.
  Future<String?> readCurrentUserId();

  /// Sets `current_user_id` to [userId].
  Future<void> writeCurrentUserId(String userId);

  /// Removes `current_user_id`.
  Future<void> deleteCurrentUserId();
}

/// [FlutterSecureStorage] backed by libsecret / GNOME Keyring.
///
/// Does not fall back to a plain file when the keyring is unavailable.
/// A missing key is null. A failed read, write, or delete propagates.
final class SecureSessionStorage implements ISessionStorage {
  /// [storage] defaults to a keyring-backed [FlutterSecureStorage].
  const new({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  /// The only session key.
  static const currentUserIdKey = 'current_user_id';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readCurrentUserId() {
    return _storage.read(key: currentUserIdKey);
  }

  @override
  Future<void> writeCurrentUserId(String userId) {
    return _storage.write(key: currentUserIdKey, value: userId);
  }

  @override
  Future<void> deleteCurrentUserId() {
    return _storage.delete(key: currentUserIdKey);
  }
}
