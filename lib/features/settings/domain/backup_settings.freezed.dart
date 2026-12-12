// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'backup_settings.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BackupSettings {

 bool get isEnabled; String get directoryPath; bool get backupOnStartup; int get retentionDays;
/// Create a copy of BackupSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BackupSettingsCopyWith<BackupSettings> get copyWith => _$BackupSettingsCopyWithImpl<BackupSettings>(this as BackupSettings, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BackupSettings;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BackupSettings&&(identical(other.isEnabled, _this.isEnabled) || other.isEnabled == _this.isEnabled)&&(identical(other.directoryPath, _this.directoryPath) || other.directoryPath == _this.directoryPath)&&(identical(other.backupOnStartup, _this.backupOnStartup) || other.backupOnStartup == _this.backupOnStartup)&&(identical(other.retentionDays, _this.retentionDays) || other.retentionDays == _this.retentionDays));
}


@override
int get hashCode {
  final _this = this as BackupSettings;
  return Object.hash(runtimeType,_this.isEnabled,_this.directoryPath,_this.backupOnStartup,_this.retentionDays);
}

@override
String toString() {
  final _this = this as BackupSettings;
  return 'BackupSettings(isEnabled: ${_this.isEnabled}, directoryPath: ${_this.directoryPath}, backupOnStartup: ${_this.backupOnStartup}, retentionDays: ${_this.retentionDays})';
}


}

/// @nodoc
abstract mixin class $BackupSettingsCopyWith<$Res>  {
  factory $BackupSettingsCopyWith(BackupSettings value, $Res Function(BackupSettings) _then) = _$BackupSettingsCopyWithImpl;
@useResult
$Res call({
 bool isEnabled, String directoryPath, bool backupOnStartup, int retentionDays
});




}
/// @nodoc
class _$BackupSettingsCopyWithImpl<$Res>
    implements $BackupSettingsCopyWith<$Res> {
  _$BackupSettingsCopyWithImpl(this._self, this._then);

  final BackupSettings _self;
  final $Res Function(BackupSettings) _then;

/// Create a copy of BackupSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isEnabled = null,Object? directoryPath = null,Object? backupOnStartup = null,Object? retentionDays = null,}) {
  return _then(BackupSettings(
isEnabled: null == isEnabled ? _self.isEnabled : isEnabled // ignore: cast_nullable_to_non_nullable
as bool,directoryPath: null == directoryPath ? _self.directoryPath : directoryPath // ignore: cast_nullable_to_non_nullable
as String,backupOnStartup: null == backupOnStartup ? _self.backupOnStartup : backupOnStartup // ignore: cast_nullable_to_non_nullable
as bool,retentionDays: null == retentionDays ? _self.retentionDays : retentionDays // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [BackupSettings].
extension BackupSettingsPatterns on BackupSettings {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BackupSettings value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BackupSettings() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BackupSettings value)  $default,){
final _that = this;
switch (_that) {
case _BackupSettings():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BackupSettings value)?  $default,){
final _that = this;
switch (_that) {
case _BackupSettings() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool isEnabled,  String directoryPath,  bool backupOnStartup,  int retentionDays)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BackupSettings() when $default != null:
return $default(_that.isEnabled,_that.directoryPath,_that.backupOnStartup,_that.retentionDays);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool isEnabled,  String directoryPath,  bool backupOnStartup,  int retentionDays)  $default,) {final _that = this;
switch (_that) {
case _BackupSettings():
return $default(_that.isEnabled,_that.directoryPath,_that.backupOnStartup,_that.retentionDays);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool isEnabled,  String directoryPath,  bool backupOnStartup,  int retentionDays)?  $default,) {final _that = this;
switch (_that) {
case _BackupSettings() when $default != null:
return $default(_that.isEnabled,_that.directoryPath,_that.backupOnStartup,_that.retentionDays);case _:
  return null;

}
}

}

/// @nodoc


class _BackupSettings implements BackupSettings {
  const _BackupSettings({this.isEnabled = false, this.directoryPath = '', this.backupOnStartup = false, this.retentionDays = RetentionDays.defaultDays});
  

@override@JsonKey() final  bool isEnabled;
@override@JsonKey() final  String directoryPath;
@override@JsonKey() final  bool backupOnStartup;
@override@JsonKey() final  int retentionDays;

/// Create a copy of BackupSettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BackupSettingsCopyWith<_BackupSettings> get copyWith => __$BackupSettingsCopyWithImpl<_BackupSettings>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BackupSettings&&(identical(other.isEnabled, isEnabled) || other.isEnabled == isEnabled)&&(identical(other.directoryPath, directoryPath) || other.directoryPath == directoryPath)&&(identical(other.backupOnStartup, backupOnStartup) || other.backupOnStartup == backupOnStartup)&&(identical(other.retentionDays, retentionDays) || other.retentionDays == retentionDays));
}


@override
int get hashCode {
    return Object.hash(runtimeType,isEnabled,directoryPath,backupOnStartup,retentionDays);
}

@override
String toString() {
    return 'BackupSettings(isEnabled: $isEnabled, directoryPath: $directoryPath, backupOnStartup: $backupOnStartup, retentionDays: $retentionDays)';
}


}

/// @nodoc
abstract mixin class _$BackupSettingsCopyWith<$Res> implements $BackupSettingsCopyWith<$Res> {
  factory _$BackupSettingsCopyWith(_BackupSettings value, $Res Function(_BackupSettings) _then) = __$BackupSettingsCopyWithImpl;
@override @useResult
$Res call({
 bool isEnabled, String directoryPath, bool backupOnStartup, int retentionDays
});




}
/// @nodoc
class __$BackupSettingsCopyWithImpl<$Res>
    implements _$BackupSettingsCopyWith<$Res> {
  __$BackupSettingsCopyWithImpl(this._self, this._then);

  final _BackupSettings _self;
  final $Res Function(_BackupSettings) _then;

/// Create a copy of BackupSettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isEnabled = null,Object? directoryPath = null,Object? backupOnStartup = null,Object? retentionDays = null,}) {
  return _then(_BackupSettings(
isEnabled: null == isEnabled ? _self.isEnabled : isEnabled // ignore: cast_nullable_to_non_nullable
as bool,directoryPath: null == directoryPath ? _self.directoryPath : directoryPath // ignore: cast_nullable_to_non_nullable
as String,backupOnStartup: null == backupOnStartup ? _self.backupOnStartup : backupOnStartup // ignore: cast_nullable_to_non_nullable
as bool,retentionDays: null == retentionDays ? _self.retentionDays : retentionDays // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
