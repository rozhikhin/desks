// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'restore_result.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$RestoreResult {

 String get sourceFilePath; int get restoredSchemaVersion; bool get migrated; String? get safetyBackupPath;
/// Create a copy of RestoreResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RestoreResultCopyWith<RestoreResult> get copyWith => _$RestoreResultCopyWithImpl<RestoreResult>(this as RestoreResult, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as RestoreResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RestoreResult&&(identical(other.sourceFilePath, _this.sourceFilePath) || other.sourceFilePath == _this.sourceFilePath)&&(identical(other.restoredSchemaVersion, _this.restoredSchemaVersion) || other.restoredSchemaVersion == _this.restoredSchemaVersion)&&(identical(other.migrated, _this.migrated) || other.migrated == _this.migrated)&&(identical(other.safetyBackupPath, _this.safetyBackupPath) || other.safetyBackupPath == _this.safetyBackupPath));
}


@override
int get hashCode {
  final _this = this as RestoreResult;
  return Object.hash(runtimeType,_this.sourceFilePath,_this.restoredSchemaVersion,_this.migrated,_this.safetyBackupPath);
}

@override
String toString() {
  final _this = this as RestoreResult;
  return 'RestoreResult(sourceFilePath: ${_this.sourceFilePath}, restoredSchemaVersion: ${_this.restoredSchemaVersion}, migrated: ${_this.migrated}, safetyBackupPath: ${_this.safetyBackupPath})';
}


}

/// @nodoc
abstract mixin class $RestoreResultCopyWith<$Res>  {
  factory $RestoreResultCopyWith(RestoreResult value, $Res Function(RestoreResult) _then) = _$RestoreResultCopyWithImpl;
@useResult
$Res call({
 String sourceFilePath, int restoredSchemaVersion, bool migrated, String? safetyBackupPath
});




}
/// @nodoc
class _$RestoreResultCopyWithImpl<$Res>
    implements $RestoreResultCopyWith<$Res> {
  _$RestoreResultCopyWithImpl(this._self, this._then);

  final RestoreResult _self;
  final $Res Function(RestoreResult) _then;

/// Create a copy of RestoreResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sourceFilePath = null,Object? restoredSchemaVersion = null,Object? migrated = null,Object? safetyBackupPath = freezed,}) {
  return _then(RestoreResult(
sourceFilePath: null == sourceFilePath ? _self.sourceFilePath : sourceFilePath // ignore: cast_nullable_to_non_nullable
as String,restoredSchemaVersion: null == restoredSchemaVersion ? _self.restoredSchemaVersion : restoredSchemaVersion // ignore: cast_nullable_to_non_nullable
as int,migrated: null == migrated ? _self.migrated : migrated // ignore: cast_nullable_to_non_nullable
as bool,safetyBackupPath: freezed == safetyBackupPath ? _self.safetyBackupPath : safetyBackupPath // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [RestoreResult].
extension RestoreResultPatterns on RestoreResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RestoreResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RestoreResult() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RestoreResult value)  $default,){
final _that = this;
switch (_that) {
case _RestoreResult():
return $default(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RestoreResult value)?  $default,){
final _that = this;
switch (_that) {
case _RestoreResult() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String sourceFilePath,  int restoredSchemaVersion,  bool migrated,  String? safetyBackupPath)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RestoreResult() when $default != null:
return $default(_that.sourceFilePath,_that.restoredSchemaVersion,_that.migrated,_that.safetyBackupPath);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String sourceFilePath,  int restoredSchemaVersion,  bool migrated,  String? safetyBackupPath)  $default,) {final _that = this;
switch (_that) {
case _RestoreResult():
return $default(_that.sourceFilePath,_that.restoredSchemaVersion,_that.migrated,_that.safetyBackupPath);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String sourceFilePath,  int restoredSchemaVersion,  bool migrated,  String? safetyBackupPath)?  $default,) {final _that = this;
switch (_that) {
case _RestoreResult() when $default != null:
return $default(_that.sourceFilePath,_that.restoredSchemaVersion,_that.migrated,_that.safetyBackupPath);case _:
  return null;

}
}

}

/// @nodoc


class _RestoreResult implements RestoreResult {
  const _RestoreResult({required this.sourceFilePath, required this.restoredSchemaVersion, required this.migrated, this.safetyBackupPath});
  

@override final  String sourceFilePath;
@override final  int restoredSchemaVersion;
@override final  bool migrated;
@override final  String? safetyBackupPath;

/// Create a copy of RestoreResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RestoreResultCopyWith<_RestoreResult> get copyWith => __$RestoreResultCopyWithImpl<_RestoreResult>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RestoreResult&&(identical(other.sourceFilePath, sourceFilePath) || other.sourceFilePath == sourceFilePath)&&(identical(other.restoredSchemaVersion, restoredSchemaVersion) || other.restoredSchemaVersion == restoredSchemaVersion)&&(identical(other.migrated, migrated) || other.migrated == migrated)&&(identical(other.safetyBackupPath, safetyBackupPath) || other.safetyBackupPath == safetyBackupPath));
}


@override
int get hashCode {
    return Object.hash(runtimeType,sourceFilePath,restoredSchemaVersion,migrated,safetyBackupPath);
}

@override
String toString() {
    return 'RestoreResult(sourceFilePath: $sourceFilePath, restoredSchemaVersion: $restoredSchemaVersion, migrated: $migrated, safetyBackupPath: $safetyBackupPath)';
}


}

/// @nodoc
abstract mixin class _$RestoreResultCopyWith<$Res> implements $RestoreResultCopyWith<$Res> {
  factory _$RestoreResultCopyWith(_RestoreResult value, $Res Function(_RestoreResult) _then) = __$RestoreResultCopyWithImpl;
@override @useResult
$Res call({
 String sourceFilePath, int restoredSchemaVersion, bool migrated, String? safetyBackupPath
});




}
/// @nodoc
class __$RestoreResultCopyWithImpl<$Res>
    implements _$RestoreResultCopyWith<$Res> {
  __$RestoreResultCopyWithImpl(this._self, this._then);

  final _RestoreResult _self;
  final $Res Function(_RestoreResult) _then;

/// Create a copy of RestoreResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sourceFilePath = null,Object? restoredSchemaVersion = null,Object? migrated = null,Object? safetyBackupPath = freezed,}) {
  return _then(_RestoreResult(
sourceFilePath: null == sourceFilePath ? _self.sourceFilePath : sourceFilePath // ignore: cast_nullable_to_non_nullable
as String,restoredSchemaVersion: null == restoredSchemaVersion ? _self.restoredSchemaVersion : restoredSchemaVersion // ignore: cast_nullable_to_non_nullable
as int,migrated: null == migrated ? _self.migrated : migrated // ignore: cast_nullable_to_non_nullable
as bool,safetyBackupPath: freezed == safetyBackupPath ? _self.safetyBackupPath : safetyBackupPath // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
