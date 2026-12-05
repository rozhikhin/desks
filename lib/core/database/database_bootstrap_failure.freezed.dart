// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'database_bootstrap_failure.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$DatabaseBootstrapFailure {

 String get dbPath;
/// Create a copy of DatabaseBootstrapFailure
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DatabaseBootstrapFailureCopyWith<DatabaseBootstrapFailure> get copyWith => _$DatabaseBootstrapFailureCopyWithImpl<DatabaseBootstrapFailure>(this as DatabaseBootstrapFailure, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as DatabaseBootstrapFailure;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DatabaseBootstrapFailure&&(identical(other.dbPath, _this.dbPath) || other.dbPath == _this.dbPath));
}


@override
int get hashCode {
  final _this = this as DatabaseBootstrapFailure;
  return Object.hash(runtimeType,_this.dbPath);
}

@override
String toString() {
  final _this = this as DatabaseBootstrapFailure;
  return 'DatabaseBootstrapFailure(dbPath: ${_this.dbPath})';
}


}

/// @nodoc
abstract mixin class $DatabaseBootstrapFailureCopyWith<$Res>  {
  factory $DatabaseBootstrapFailureCopyWith(DatabaseBootstrapFailure value, $Res Function(DatabaseBootstrapFailure) _then) = _$DatabaseBootstrapFailureCopyWithImpl;
@useResult
$Res call({
 String dbPath
});




}
/// @nodoc
class _$DatabaseBootstrapFailureCopyWithImpl<$Res>
    implements $DatabaseBootstrapFailureCopyWith<$Res> {
  _$DatabaseBootstrapFailureCopyWithImpl(this._self, this._then);

  final DatabaseBootstrapFailure _self;
  final $Res Function(DatabaseBootstrapFailure) _then;

/// Create a copy of DatabaseBootstrapFailure
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? dbPath = null,}) {
  return _then(_self.copyWith(
dbPath: null == dbPath ? _self.dbPath : dbPath // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [DatabaseBootstrapFailure].
extension DatabaseBootstrapFailurePatterns on DatabaseBootstrapFailure {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( DatabaseOpenFailed value)?  openFailed,TResult Function( DatabaseCorrupted value)?  corruptedDatabase,TResult Function( DatabaseBackupFailed value)?  backupFailed,TResult Function( DatabaseMigrationFailed value)?  migrationFailed,TResult Function( DatabaseUnsupportedSchemaVersion value)?  unsupportedSchemaVersion,required TResult orElse(),}){
final _that = this;
switch (_that) {
case DatabaseOpenFailed() when openFailed != null:
return openFailed(_that);case DatabaseCorrupted() when corruptedDatabase != null:
return corruptedDatabase(_that);case DatabaseBackupFailed() when backupFailed != null:
return backupFailed(_that);case DatabaseMigrationFailed() when migrationFailed != null:
return migrationFailed(_that);case DatabaseUnsupportedSchemaVersion() when unsupportedSchemaVersion != null:
return unsupportedSchemaVersion(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( DatabaseOpenFailed value)  openFailed,required TResult Function( DatabaseCorrupted value)  corruptedDatabase,required TResult Function( DatabaseBackupFailed value)  backupFailed,required TResult Function( DatabaseMigrationFailed value)  migrationFailed,required TResult Function( DatabaseUnsupportedSchemaVersion value)  unsupportedSchemaVersion,}){
final _that = this;
switch (_that) {
case DatabaseOpenFailed():
return openFailed(_that);case DatabaseCorrupted():
return corruptedDatabase(_that);case DatabaseBackupFailed():
return backupFailed(_that);case DatabaseMigrationFailed():
return migrationFailed(_that);case DatabaseUnsupportedSchemaVersion():
return unsupportedSchemaVersion(_that);}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( DatabaseOpenFailed value)?  openFailed,TResult? Function( DatabaseCorrupted value)?  corruptedDatabase,TResult? Function( DatabaseBackupFailed value)?  backupFailed,TResult? Function( DatabaseMigrationFailed value)?  migrationFailed,TResult? Function( DatabaseUnsupportedSchemaVersion value)?  unsupportedSchemaVersion,}){
final _that = this;
switch (_that) {
case DatabaseOpenFailed() when openFailed != null:
return openFailed(_that);case DatabaseCorrupted() when corruptedDatabase != null:
return corruptedDatabase(_that);case DatabaseBackupFailed() when backupFailed != null:
return backupFailed(_that);case DatabaseMigrationFailed() when migrationFailed != null:
return migrationFailed(_that);case DatabaseUnsupportedSchemaVersion() when unsupportedSchemaVersion != null:
return unsupportedSchemaVersion(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( String dbPath,  String message)?  openFailed,TResult Function( String dbPath,  String message)?  corruptedDatabase,TResult Function( String dbPath,  String backupPath,  String message)?  backupFailed,TResult Function( String dbPath,  int fromVersion,  int toVersion,  String message)?  migrationFailed,TResult Function( String dbPath,  int userVersion,  int targetSchemaVersion)?  unsupportedSchemaVersion,required TResult orElse(),}) {final _that = this;
switch (_that) {
case DatabaseOpenFailed() when openFailed != null:
return openFailed(_that.dbPath,_that.message);case DatabaseCorrupted() when corruptedDatabase != null:
return corruptedDatabase(_that.dbPath,_that.message);case DatabaseBackupFailed() when backupFailed != null:
return backupFailed(_that.dbPath,_that.backupPath,_that.message);case DatabaseMigrationFailed() when migrationFailed != null:
return migrationFailed(_that.dbPath,_that.fromVersion,_that.toVersion,_that.message);case DatabaseUnsupportedSchemaVersion() when unsupportedSchemaVersion != null:
return unsupportedSchemaVersion(_that.dbPath,_that.userVersion,_that.targetSchemaVersion);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( String dbPath,  String message)  openFailed,required TResult Function( String dbPath,  String message)  corruptedDatabase,required TResult Function( String dbPath,  String backupPath,  String message)  backupFailed,required TResult Function( String dbPath,  int fromVersion,  int toVersion,  String message)  migrationFailed,required TResult Function( String dbPath,  int userVersion,  int targetSchemaVersion)  unsupportedSchemaVersion,}) {final _that = this;
switch (_that) {
case DatabaseOpenFailed():
return openFailed(_that.dbPath,_that.message);case DatabaseCorrupted():
return corruptedDatabase(_that.dbPath,_that.message);case DatabaseBackupFailed():
return backupFailed(_that.dbPath,_that.backupPath,_that.message);case DatabaseMigrationFailed():
return migrationFailed(_that.dbPath,_that.fromVersion,_that.toVersion,_that.message);case DatabaseUnsupportedSchemaVersion():
return unsupportedSchemaVersion(_that.dbPath,_that.userVersion,_that.targetSchemaVersion);}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( String dbPath,  String message)?  openFailed,TResult? Function( String dbPath,  String message)?  corruptedDatabase,TResult? Function( String dbPath,  String backupPath,  String message)?  backupFailed,TResult? Function( String dbPath,  int fromVersion,  int toVersion,  String message)?  migrationFailed,TResult? Function( String dbPath,  int userVersion,  int targetSchemaVersion)?  unsupportedSchemaVersion,}) {final _that = this;
switch (_that) {
case DatabaseOpenFailed() when openFailed != null:
return openFailed(_that.dbPath,_that.message);case DatabaseCorrupted() when corruptedDatabase != null:
return corruptedDatabase(_that.dbPath,_that.message);case DatabaseBackupFailed() when backupFailed != null:
return backupFailed(_that.dbPath,_that.backupPath,_that.message);case DatabaseMigrationFailed() when migrationFailed != null:
return migrationFailed(_that.dbPath,_that.fromVersion,_that.toVersion,_that.message);case DatabaseUnsupportedSchemaVersion() when unsupportedSchemaVersion != null:
return unsupportedSchemaVersion(_that.dbPath,_that.userVersion,_that.targetSchemaVersion);case _:
  return null;

}
}

}

/// @nodoc


class DatabaseOpenFailed implements DatabaseBootstrapFailure {
  const DatabaseOpenFailed({required this.dbPath, required this.message});
  

@override final  String dbPath;
 final  String message;

/// Create a copy of DatabaseBootstrapFailure
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DatabaseOpenFailedCopyWith<DatabaseOpenFailed> get copyWith => _$DatabaseOpenFailedCopyWithImpl<DatabaseOpenFailed>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DatabaseOpenFailed&&(identical(other.dbPath, dbPath) || other.dbPath == dbPath)&&(identical(other.message, message) || other.message == message));
}


@override
int get hashCode {
    return Object.hash(runtimeType,dbPath,message);
}

@override
String toString() {
    return 'DatabaseBootstrapFailure.openFailed(dbPath: $dbPath, message: $message)';
}


}

/// @nodoc
abstract mixin class $DatabaseOpenFailedCopyWith<$Res> implements $DatabaseBootstrapFailureCopyWith<$Res> {
  factory $DatabaseOpenFailedCopyWith(DatabaseOpenFailed value, $Res Function(DatabaseOpenFailed) _then) = _$DatabaseOpenFailedCopyWithImpl;
@override @useResult
$Res call({
 String dbPath, String message
});




}
/// @nodoc
class _$DatabaseOpenFailedCopyWithImpl<$Res>
    implements $DatabaseOpenFailedCopyWith<$Res> {
  _$DatabaseOpenFailedCopyWithImpl(this._self, this._then);

  final DatabaseOpenFailed _self;
  final $Res Function(DatabaseOpenFailed) _then;

/// Create a copy of DatabaseBootstrapFailure
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? dbPath = null,Object? message = null,}) {
  return _then(DatabaseOpenFailed(
dbPath: null == dbPath ? _self.dbPath : dbPath // ignore: cast_nullable_to_non_nullable
as String,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class DatabaseCorrupted implements DatabaseBootstrapFailure {
  const DatabaseCorrupted({required this.dbPath, required this.message});
  

@override final  String dbPath;
 final  String message;

/// Create a copy of DatabaseBootstrapFailure
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DatabaseCorruptedCopyWith<DatabaseCorrupted> get copyWith => _$DatabaseCorruptedCopyWithImpl<DatabaseCorrupted>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DatabaseCorrupted&&(identical(other.dbPath, dbPath) || other.dbPath == dbPath)&&(identical(other.message, message) || other.message == message));
}


@override
int get hashCode {
    return Object.hash(runtimeType,dbPath,message);
}

@override
String toString() {
    return 'DatabaseBootstrapFailure.corruptedDatabase(dbPath: $dbPath, message: $message)';
}


}

/// @nodoc
abstract mixin class $DatabaseCorruptedCopyWith<$Res> implements $DatabaseBootstrapFailureCopyWith<$Res> {
  factory $DatabaseCorruptedCopyWith(DatabaseCorrupted value, $Res Function(DatabaseCorrupted) _then) = _$DatabaseCorruptedCopyWithImpl;
@override @useResult
$Res call({
 String dbPath, String message
});




}
/// @nodoc
class _$DatabaseCorruptedCopyWithImpl<$Res>
    implements $DatabaseCorruptedCopyWith<$Res> {
  _$DatabaseCorruptedCopyWithImpl(this._self, this._then);

  final DatabaseCorrupted _self;
  final $Res Function(DatabaseCorrupted) _then;

/// Create a copy of DatabaseBootstrapFailure
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? dbPath = null,Object? message = null,}) {
  return _then(DatabaseCorrupted(
dbPath: null == dbPath ? _self.dbPath : dbPath // ignore: cast_nullable_to_non_nullable
as String,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class DatabaseBackupFailed implements DatabaseBootstrapFailure {
  const DatabaseBackupFailed({required this.dbPath, required this.backupPath, required this.message});
  

@override final  String dbPath;
 final  String backupPath;
 final  String message;

/// Create a copy of DatabaseBootstrapFailure
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DatabaseBackupFailedCopyWith<DatabaseBackupFailed> get copyWith => _$DatabaseBackupFailedCopyWithImpl<DatabaseBackupFailed>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DatabaseBackupFailed&&(identical(other.dbPath, dbPath) || other.dbPath == dbPath)&&(identical(other.backupPath, backupPath) || other.backupPath == backupPath)&&(identical(other.message, message) || other.message == message));
}


@override
int get hashCode {
    return Object.hash(runtimeType,dbPath,backupPath,message);
}

@override
String toString() {
    return 'DatabaseBootstrapFailure.backupFailed(dbPath: $dbPath, backupPath: $backupPath, message: $message)';
}


}

/// @nodoc
abstract mixin class $DatabaseBackupFailedCopyWith<$Res> implements $DatabaseBootstrapFailureCopyWith<$Res> {
  factory $DatabaseBackupFailedCopyWith(DatabaseBackupFailed value, $Res Function(DatabaseBackupFailed) _then) = _$DatabaseBackupFailedCopyWithImpl;
@override @useResult
$Res call({
 String dbPath, String backupPath, String message
});




}
/// @nodoc
class _$DatabaseBackupFailedCopyWithImpl<$Res>
    implements $DatabaseBackupFailedCopyWith<$Res> {
  _$DatabaseBackupFailedCopyWithImpl(this._self, this._then);

  final DatabaseBackupFailed _self;
  final $Res Function(DatabaseBackupFailed) _then;

/// Create a copy of DatabaseBootstrapFailure
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? dbPath = null,Object? backupPath = null,Object? message = null,}) {
  return _then(DatabaseBackupFailed(
dbPath: null == dbPath ? _self.dbPath : dbPath // ignore: cast_nullable_to_non_nullable
as String,backupPath: null == backupPath ? _self.backupPath : backupPath // ignore: cast_nullable_to_non_nullable
as String,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class DatabaseMigrationFailed implements DatabaseBootstrapFailure {
  const DatabaseMigrationFailed({required this.dbPath, required this.fromVersion, required this.toVersion, required this.message});
  

@override final  String dbPath;
 final  int fromVersion;
 final  int toVersion;
 final  String message;

/// Create a copy of DatabaseBootstrapFailure
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DatabaseMigrationFailedCopyWith<DatabaseMigrationFailed> get copyWith => _$DatabaseMigrationFailedCopyWithImpl<DatabaseMigrationFailed>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DatabaseMigrationFailed&&(identical(other.dbPath, dbPath) || other.dbPath == dbPath)&&(identical(other.fromVersion, fromVersion) || other.fromVersion == fromVersion)&&(identical(other.toVersion, toVersion) || other.toVersion == toVersion)&&(identical(other.message, message) || other.message == message));
}


@override
int get hashCode {
    return Object.hash(runtimeType,dbPath,fromVersion,toVersion,message);
}

@override
String toString() {
    return 'DatabaseBootstrapFailure.migrationFailed(dbPath: $dbPath, fromVersion: $fromVersion, toVersion: $toVersion, message: $message)';
}


}

/// @nodoc
abstract mixin class $DatabaseMigrationFailedCopyWith<$Res> implements $DatabaseBootstrapFailureCopyWith<$Res> {
  factory $DatabaseMigrationFailedCopyWith(DatabaseMigrationFailed value, $Res Function(DatabaseMigrationFailed) _then) = _$DatabaseMigrationFailedCopyWithImpl;
@override @useResult
$Res call({
 String dbPath, int fromVersion, int toVersion, String message
});




}
/// @nodoc
class _$DatabaseMigrationFailedCopyWithImpl<$Res>
    implements $DatabaseMigrationFailedCopyWith<$Res> {
  _$DatabaseMigrationFailedCopyWithImpl(this._self, this._then);

  final DatabaseMigrationFailed _self;
  final $Res Function(DatabaseMigrationFailed) _then;

/// Create a copy of DatabaseBootstrapFailure
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? dbPath = null,Object? fromVersion = null,Object? toVersion = null,Object? message = null,}) {
  return _then(DatabaseMigrationFailed(
dbPath: null == dbPath ? _self.dbPath : dbPath // ignore: cast_nullable_to_non_nullable
as String,fromVersion: null == fromVersion ? _self.fromVersion : fromVersion // ignore: cast_nullable_to_non_nullable
as int,toVersion: null == toVersion ? _self.toVersion : toVersion // ignore: cast_nullable_to_non_nullable
as int,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class DatabaseUnsupportedSchemaVersion implements DatabaseBootstrapFailure {
  const DatabaseUnsupportedSchemaVersion({required this.dbPath, required this.userVersion, required this.targetSchemaVersion});
  

@override final  String dbPath;
 final  int userVersion;
 final  int targetSchemaVersion;

/// Create a copy of DatabaseBootstrapFailure
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DatabaseUnsupportedSchemaVersionCopyWith<DatabaseUnsupportedSchemaVersion> get copyWith => _$DatabaseUnsupportedSchemaVersionCopyWithImpl<DatabaseUnsupportedSchemaVersion>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DatabaseUnsupportedSchemaVersion&&(identical(other.dbPath, dbPath) || other.dbPath == dbPath)&&(identical(other.userVersion, userVersion) || other.userVersion == userVersion)&&(identical(other.targetSchemaVersion, targetSchemaVersion) || other.targetSchemaVersion == targetSchemaVersion));
}


@override
int get hashCode {
    return Object.hash(runtimeType,dbPath,userVersion,targetSchemaVersion);
}

@override
String toString() {
    return 'DatabaseBootstrapFailure.unsupportedSchemaVersion(dbPath: $dbPath, userVersion: $userVersion, targetSchemaVersion: $targetSchemaVersion)';
}


}

/// @nodoc
abstract mixin class $DatabaseUnsupportedSchemaVersionCopyWith<$Res> implements $DatabaseBootstrapFailureCopyWith<$Res> {
  factory $DatabaseUnsupportedSchemaVersionCopyWith(DatabaseUnsupportedSchemaVersion value, $Res Function(DatabaseUnsupportedSchemaVersion) _then) = _$DatabaseUnsupportedSchemaVersionCopyWithImpl;
@override @useResult
$Res call({
 String dbPath, int userVersion, int targetSchemaVersion
});




}
/// @nodoc
class _$DatabaseUnsupportedSchemaVersionCopyWithImpl<$Res>
    implements $DatabaseUnsupportedSchemaVersionCopyWith<$Res> {
  _$DatabaseUnsupportedSchemaVersionCopyWithImpl(this._self, this._then);

  final DatabaseUnsupportedSchemaVersion _self;
  final $Res Function(DatabaseUnsupportedSchemaVersion) _then;

/// Create a copy of DatabaseBootstrapFailure
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? dbPath = null,Object? userVersion = null,Object? targetSchemaVersion = null,}) {
  return _then(DatabaseUnsupportedSchemaVersion(
dbPath: null == dbPath ? _self.dbPath : dbPath // ignore: cast_nullable_to_non_nullable
as String,userVersion: null == userVersion ? _self.userVersion : userVersion // ignore: cast_nullable_to_non_nullable
as int,targetSchemaVersion: null == targetSchemaVersion ? _self.targetSchemaVersion : targetSchemaVersion // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
