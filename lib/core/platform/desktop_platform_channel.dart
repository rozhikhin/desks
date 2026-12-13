import 'package:desks/core/domain/failure.dart';
import 'package:desks/core/logging/app_logger.dart';
import 'package:flutter/services.dart';
import 'package:fpdart/fpdart.dart';

/// Failure returned when the native directory chooser cannot be opened.
enum DirectoryPickerFailure implements Failure {
  /// Native directory dialog is unavailable or returned a platform error.
  unavailable,
}

/// Failure returned when the native backup file chooser cannot be opened.
enum FilePickerFailure implements Failure {
  /// Native file dialog is unavailable or returned a platform error.
  unavailable,
}

/// Launches external HTTPS URLs in the system browser.
abstract interface class IExternalUrlLauncher {
  /// Opens [uri] in the desktop's default browser. Returns `true` on success.
  Future<bool> openUrl(Uri uri);
}

/// Opens a native desktop directory selection dialog.
abstract interface class IDirectoryPicker {
  /// Prompts the user to pick a directory.
  ///
  /// Returns `Right(path)` when confirmed, `Right(null)` when cancelled, or
  /// `Left(DirectoryPickerFailure.unavailable)` when the native dialog fails.
  Future<Either<DirectoryPickerFailure, String?>> pickDirectory({
    String? initialDirectory,
  });
}

/// Opens a native desktop file selection dialog for SQLite backup files.
abstract interface class IBackupFilePicker {
  /// Prompts the user to pick a backup file.
  ///
  /// Returns `Right(path)` when confirmed, `Right(null)` when cancelled, or
  /// `Left(FilePickerFailure.unavailable)` when the native dialog fails.
  Future<Either<FilePickerFailure, String?>> pickBackupFile({
    String? initialDirectory,
  });
}

/// Linux GTK3 implementation backed by `MethodChannel('ru.itwk.desks/desktop')`.
final class MethodChannelDesktopPlatform
    implements IExternalUrlLauncher, IDirectoryPicker, IBackupFilePicker {
  /// `channel` defaults to [defaultChannel].
  const new({
    this._channel = defaultChannel,
    this._logger = const AppLogger.noop(),
  });

  /// Name of the native Linux runner method channel.
  static const String channelName = 'ru.itwk.desks/desktop';

  /// Default platform channel wired in `linux/runner/desktop_platform_channel.cc`.
  static const MethodChannel defaultChannel = MethodChannel(channelName);

  final MethodChannel _channel;
  final AppLogger _logger;

  @override
  Future<bool> openUrl(Uri uri) async {
    if (uri.scheme != 'https' || uri.host.isEmpty) {
      _logger.warning('Rejected non-HTTPS external URL: $uri');
      return false;
    }
    try {
      final opened = await _channel.invokeMethod<bool>(
        'openUrl',
        <String, Object?>{'url': uri.toString()},
      );
      return opened ?? false;
    } on MissingPluginException catch (error, stackTrace) {
      _logger.warning('Desktop openUrl channel unavailable', error, stackTrace);
      return false;
    } on PlatformException catch (error, stackTrace) {
      _logger.warning('Failed to open external URL', error, stackTrace);
      return false;
    }
  }

  @override
  Future<Either<DirectoryPickerFailure, String?>> pickDirectory({
    String? initialDirectory,
  }) async {
    try {
      final trimmed = initialDirectory?.trim();
      final selected = await _channel.invokeMethod<String>(
        'pickDirectory',
        <String, Object?>{
          'title': 'Выбор каталога для резервных копий',
          if (trimmed != null && trimmed.isNotEmpty)
            'initialDirectory': trimmed,
        },
      );
      return Right(selected);
    } on MissingPluginException catch (error, stackTrace) {
      _logger.warning(
        'Desktop pickDirectory channel unavailable',
        error,
        stackTrace,
      );
      return const Left(DirectoryPickerFailure.unavailable);
    } on PlatformException catch (error, stackTrace) {
      _logger.warning('Failed to pick directory', error, stackTrace);
      return const Left(DirectoryPickerFailure.unavailable);
    }
  }

  @override
  Future<Either<FilePickerFailure, String?>> pickBackupFile({
    String? initialDirectory,
  }) async {
    try {
      final trimmed = initialDirectory?.trim();
      final selected = await _channel.invokeMethod<String>(
        'pickBackupFile',
        <String, Object?>{
          'title': 'Выбор файла резервной копии',
          if (trimmed != null && trimmed.isNotEmpty)
            'initialDirectory': trimmed,
        },
      );
      return Right(selected);
    } on MissingPluginException catch (error, stackTrace) {
      _logger.warning(
        'Desktop pickBackupFile channel unavailable',
        error,
        stackTrace,
      );
      return const Left(FilePickerFailure.unavailable);
    } on PlatformException catch (error, stackTrace) {
      _logger.warning('Failed to pick backup file', error, stackTrace);
      return const Left(FilePickerFailure.unavailable);
    }
  }
}
