// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'backup_result.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BackupResult {

 String get backupFilePath; DateTime get createdAtUtc; int get deletedExpiredCount; int get failedDeleteCount;
/// Create a copy of BackupResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BackupResultCopyWith<BackupResult> get copyWith => _$BackupResultCopyWithImpl<BackupResult>(this as BackupResult, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BackupResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BackupResult&&(identical(other.backupFilePath, _this.backupFilePath) || other.backupFilePath == _this.backupFilePath)&&(identical(other.createdAtUtc, _this.createdAtUtc) || other.createdAtUtc == _this.createdAtUtc)&&(identical(other.deletedExpiredCount, _this.deletedExpiredCount) || other.deletedExpiredCount == _this.deletedExpiredCount)&&(identical(other.failedDeleteCount, _this.failedDeleteCount) || other.failedDeleteCount == _this.failedDeleteCount));
}


@override
int get hashCode {
  final _this = this as BackupResult;
  return Object.hash(runtimeType,_this.backupFilePath,_this.createdAtUtc,_this.deletedExpiredCount,_this.failedDeleteCount);
}

@override
String toString() {
  final _this = this as BackupResult;
  return 'BackupResult(backupFilePath: ${_this.backupFilePath}, createdAtUtc: ${_this.createdAtUtc}, deletedExpiredCount: ${_this.deletedExpiredCount}, failedDeleteCount: ${_this.failedDeleteCount})';
}


}

/// @nodoc
abstract mixin class $BackupResultCopyWith<$Res>  {
  factory $BackupResultCopyWith(BackupResult value, $Res Function(BackupResult) _then) = _$BackupResultCopyWithImpl;
@useResult
$Res call({
 String backupFilePath, DateTime createdAtUtc, int deletedExpiredCount, int failedDeleteCount
});




}
/// @nodoc
class _$BackupResultCopyWithImpl<$Res>
    implements $BackupResultCopyWith<$Res> {
  _$BackupResultCopyWithImpl(this._self, this._then);

  final BackupResult _self;
  final $Res Function(BackupResult) _then;

/// Create a copy of BackupResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? backupFilePath = null,Object? createdAtUtc = null,Object? deletedExpiredCount = null,Object? failedDeleteCount = null,}) {
  return _then(BackupResult(
backupFilePath: null == backupFilePath ? _self.backupFilePath : backupFilePath // ignore: cast_nullable_to_non_nullable
as String,createdAtUtc: null == createdAtUtc ? _self.createdAtUtc : createdAtUtc // ignore: cast_nullable_to_non_nullable
as DateTime,deletedExpiredCount: null == deletedExpiredCount ? _self.deletedExpiredCount : deletedExpiredCount // ignore: cast_nullable_to_non_nullable
as int,failedDeleteCount: null == failedDeleteCount ? _self.failedDeleteCount : failedDeleteCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [BackupResult].
extension BackupResultPatterns on BackupResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BackupResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BackupResult() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BackupResult value)  $default,){
final _that = this;
switch (_that) {
case _BackupResult():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BackupResult value)?  $default,){
final _that = this;
switch (_that) {
case _BackupResult() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String backupFilePath,  DateTime createdAtUtc,  int deletedExpiredCount,  int failedDeleteCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BackupResult() when $default != null:
return $default(_that.backupFilePath,_that.createdAtUtc,_that.deletedExpiredCount,_that.failedDeleteCount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String backupFilePath,  DateTime createdAtUtc,  int deletedExpiredCount,  int failedDeleteCount)  $default,) {final _that = this;
switch (_that) {
case _BackupResult():
return $default(_that.backupFilePath,_that.createdAtUtc,_that.deletedExpiredCount,_that.failedDeleteCount);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String backupFilePath,  DateTime createdAtUtc,  int deletedExpiredCount,  int failedDeleteCount)?  $default,) {final _that = this;
switch (_that) {
case _BackupResult() when $default != null:
return $default(_that.backupFilePath,_that.createdAtUtc,_that.deletedExpiredCount,_that.failedDeleteCount);case _:
  return null;

}
}

}

/// @nodoc


class _BackupResult implements BackupResult {
  const _BackupResult({required this.backupFilePath, required this.createdAtUtc, required this.deletedExpiredCount, this.failedDeleteCount = 0});
  

@override final  String backupFilePath;
@override final  DateTime createdAtUtc;
@override final  int deletedExpiredCount;
@override@JsonKey() final  int failedDeleteCount;

/// Create a copy of BackupResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BackupResultCopyWith<_BackupResult> get copyWith => __$BackupResultCopyWithImpl<_BackupResult>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BackupResult&&(identical(other.backupFilePath, backupFilePath) || other.backupFilePath == backupFilePath)&&(identical(other.createdAtUtc, createdAtUtc) || other.createdAtUtc == createdAtUtc)&&(identical(other.deletedExpiredCount, deletedExpiredCount) || other.deletedExpiredCount == deletedExpiredCount)&&(identical(other.failedDeleteCount, failedDeleteCount) || other.failedDeleteCount == failedDeleteCount));
}


@override
int get hashCode {
    return Object.hash(runtimeType,backupFilePath,createdAtUtc,deletedExpiredCount,failedDeleteCount);
}

@override
String toString() {
    return 'BackupResult(backupFilePath: $backupFilePath, createdAtUtc: $createdAtUtc, deletedExpiredCount: $deletedExpiredCount, failedDeleteCount: $failedDeleteCount)';
}


}

/// @nodoc
abstract mixin class _$BackupResultCopyWith<$Res> implements $BackupResultCopyWith<$Res> {
  factory _$BackupResultCopyWith(_BackupResult value, $Res Function(_BackupResult) _then) = __$BackupResultCopyWithImpl;
@override @useResult
$Res call({
 String backupFilePath, DateTime createdAtUtc, int deletedExpiredCount, int failedDeleteCount
});




}
/// @nodoc
class __$BackupResultCopyWithImpl<$Res>
    implements _$BackupResultCopyWith<$Res> {
  __$BackupResultCopyWithImpl(this._self, this._then);

  final _BackupResult _self;
  final $Res Function(_BackupResult) _then;

/// Create a copy of BackupResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? backupFilePath = null,Object? createdAtUtc = null,Object? deletedExpiredCount = null,Object? failedDeleteCount = null,}) {
  return _then(_BackupResult(
backupFilePath: null == backupFilePath ? _self.backupFilePath : backupFilePath // ignore: cast_nullable_to_non_nullable
as String,createdAtUtc: null == createdAtUtc ? _self.createdAtUtc : createdAtUtc // ignore: cast_nullable_to_non_nullable
as DateTime,deletedExpiredCount: null == deletedExpiredCount ? _self.deletedExpiredCount : deletedExpiredCount // ignore: cast_nullable_to_non_nullable
as int,failedDeleteCount: null == failedDeleteCount ? _self.failedDeleteCount : failedDeleteCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
