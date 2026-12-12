import 'package:freezed_annotation/freezed_annotation.dart' show immutable;

/// Pure domain policy for naming Desks backups and identifying expired files.
///
/// Only files matching `<prefix>-YYYYMMDDTHHMMSSZ[-N].db` are recognized,
/// protecting user files and isolating Release (`desks-backup`) from
/// Debug/Profile (`desks-dev-backup`).
@immutable
final class BackupFilenamePolicy {
  /// Creates a policy scoped to [prefix].
  const new({this.prefix = releasePrefix});

  /// Prefix used by installed Release builds.
  static const String releasePrefix = 'desks-backup';

  /// Prefix used by Debug/Profile builds.
  static const String devPrefix = 'desks-dev-backup';

  /// Active filename prefix before the UTC timestamp.
  final String prefix;

  RegExp get _pattern => RegExp(
    '^${RegExp.escape(prefix)}'
    r'-(\d{4})(\d{2})(\d{2})T(\d{2})(\d{2})(\d{2})Z(?:-\d+)?\.db$',
  );

  /// Formats a backup filename for [utcTime] and optional [collisionIndex].
  String formatFilename(DateTime utcTime, {int collisionIndex = 0}) {
    final utc = utcTime.toUtc();
    String two(int value) => value.toString().padLeft(2, '0');
    final year = utc.year.toString().padLeft(4, '0');
    final stamp =
        '$year${two(utc.month)}${two(utc.day)}'
        'T${two(utc.hour)}${two(utc.minute)}${two(utc.second)}Z';
    if (collisionIndex <= 0) {
      return '$prefix-$stamp.db';
    }
    return '$prefix-$stamp-$collisionIndex.db';
  }

  /// Parses the UTC timestamp from [filename], or `null` if it does not match.
  DateTime? tryParseTimestampUtc(String filename) {
    final match = _pattern.firstMatch(filename);
    if (match == null) {
      return null;
    }
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final hour = int.parse(match.group(4)!);
    final minute = int.parse(match.group(5)!);
    final second = int.parse(match.group(6)!);

    if (month < 1 ||
        month > 12 ||
        day < 1 ||
        day > 31 ||
        hour > 23 ||
        minute > 59 ||
        second > 59) {
      return null;
    }

    final parsed = DateTime.utc(year, month, day, hour, minute, second);
    if (parsed.year != year ||
        parsed.month != month ||
        parsed.day != day ||
        parsed.hour != hour ||
        parsed.minute != minute ||
        parsed.second != second) {
      return null;
    }
    return parsed;
  }

  /// Returns matching filenames strictly older than `nowUtc - retentionDays`.
  ///
  /// [excludeFilename] (typically the newly created backup) is never returned.
  List<String> findExpiredFilenames({
    required Iterable<String> filenames,
    required DateTime nowUtc,
    required int retentionDays,
    String? excludeFilename,
  }) {
    final cutoff = nowUtc.toUtc().subtract(Duration(days: retentionDays));
    final expired = <String>[];
    for (final filename in filenames) {
      if (excludeFilename != null && filename == excludeFilename) {
        continue;
      }
      final timestamp = tryParseTimestampUtc(filename);
      if (timestamp != null && timestamp.isBefore(cutoff)) {
        expired.add(filename);
      }
    }
    expired.sort();
    return expired;
  }
}
