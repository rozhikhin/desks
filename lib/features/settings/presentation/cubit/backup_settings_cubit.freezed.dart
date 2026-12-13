// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'backup_settings_cubit.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BackupSettingsState {

 bool get isLoading; bool get isEnabled; String get directoryPath; bool get backupOnStartup; String get retentionDaysText; BackupSettings get savedSettings; bool get isSaving; bool get isBackingUp; String get restoreFilePath; bool get isRestoring; String? get directoryError; String? get retentionDaysError; BackupFailure? get loadFailure; BackupFailure? get actionFailure; String? get infoMessage; String? get warningMessage; String? get restoreFileError; BackupFailure? get restoreFailure; String? get restoreInfoMessage; String? get restoreWarningMessage; BackupRunStatus get lastRunStatus; int get externalTextRevision;
/// Create a copy of BackupSettingsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BackupSettingsStateCopyWith<BackupSettingsState> get copyWith => _$BackupSettingsStateCopyWithImpl<BackupSettingsState>(this as BackupSettingsState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BackupSettingsState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BackupSettingsState&&(identical(other.isLoading, _this.isLoading) || other.isLoading == _this.isLoading)&&(identical(other.isEnabled, _this.isEnabled) || other.isEnabled == _this.isEnabled)&&(identical(other.directoryPath, _this.directoryPath) || other.directoryPath == _this.directoryPath)&&(identical(other.backupOnStartup, _this.backupOnStartup) || other.backupOnStartup == _this.backupOnStartup)&&(identical(other.retentionDaysText, _this.retentionDaysText) || other.retentionDaysText == _this.retentionDaysText)&&(identical(other.savedSettings, _this.savedSettings) || other.savedSettings == _this.savedSettings)&&(identical(other.isSaving, _this.isSaving) || other.isSaving == _this.isSaving)&&(identical(other.isBackingUp, _this.isBackingUp) || other.isBackingUp == _this.isBackingUp)&&(identical(other.restoreFilePath, _this.restoreFilePath) || other.restoreFilePath == _this.restoreFilePath)&&(identical(other.isRestoring, _this.isRestoring) || other.isRestoring == _this.isRestoring)&&(identical(other.directoryError, _this.directoryError) || other.directoryError == _this.directoryError)&&(identical(other.retentionDaysError, _this.retentionDaysError) || other.retentionDaysError == _this.retentionDaysError)&&(identical(other.loadFailure, _this.loadFailure) || other.loadFailure == _this.loadFailure)&&(identical(other.actionFailure, _this.actionFailure) || other.actionFailure == _this.actionFailure)&&(identical(other.infoMessage, _this.infoMessage) || other.infoMessage == _this.infoMessage)&&(identical(other.warningMessage, _this.warningMessage) || other.warningMessage == _this.warningMessage)&&(identical(other.restoreFileError, _this.restoreFileError) || other.restoreFileError == _this.restoreFileError)&&(identical(other.restoreFailure, _this.restoreFailure) || other.restoreFailure == _this.restoreFailure)&&(identical(other.restoreInfoMessage, _this.restoreInfoMessage) || other.restoreInfoMessage == _this.restoreInfoMessage)&&(identical(other.restoreWarningMessage, _this.restoreWarningMessage) || other.restoreWarningMessage == _this.restoreWarningMessage)&&(identical(other.lastRunStatus, _this.lastRunStatus) || other.lastRunStatus == _this.lastRunStatus)&&(identical(other.externalTextRevision, _this.externalTextRevision) || other.externalTextRevision == _this.externalTextRevision));
}


@override
int get hashCode {
  final _this = this as BackupSettingsState;
  return Object.hashAll([runtimeType,_this.isLoading,_this.isEnabled,_this.directoryPath,_this.backupOnStartup,_this.retentionDaysText,_this.savedSettings,_this.isSaving,_this.isBackingUp,_this.restoreFilePath,_this.isRestoring,_this.directoryError,_this.retentionDaysError,_this.loadFailure,_this.actionFailure,_this.infoMessage,_this.warningMessage,_this.restoreFileError,_this.restoreFailure,_this.restoreInfoMessage,_this.restoreWarningMessage,_this.lastRunStatus,_this.externalTextRevision]);
}

@override
String toString() {
  final _this = this as BackupSettingsState;
  return 'BackupSettingsState(isLoading: ${_this.isLoading}, isEnabled: ${_this.isEnabled}, directoryPath: ${_this.directoryPath}, backupOnStartup: ${_this.backupOnStartup}, retentionDaysText: ${_this.retentionDaysText}, savedSettings: ${_this.savedSettings}, isSaving: ${_this.isSaving}, isBackingUp: ${_this.isBackingUp}, restoreFilePath: ${_this.restoreFilePath}, isRestoring: ${_this.isRestoring}, directoryError: ${_this.directoryError}, retentionDaysError: ${_this.retentionDaysError}, loadFailure: ${_this.loadFailure}, actionFailure: ${_this.actionFailure}, infoMessage: ${_this.infoMessage}, warningMessage: ${_this.warningMessage}, restoreFileError: ${_this.restoreFileError}, restoreFailure: ${_this.restoreFailure}, restoreInfoMessage: ${_this.restoreInfoMessage}, restoreWarningMessage: ${_this.restoreWarningMessage}, lastRunStatus: ${_this.lastRunStatus}, externalTextRevision: ${_this.externalTextRevision})';
}


}

/// @nodoc
abstract mixin class $BackupSettingsStateCopyWith<$Res>  {
  factory $BackupSettingsStateCopyWith(BackupSettingsState value, $Res Function(BackupSettingsState) _then) = _$BackupSettingsStateCopyWithImpl;
@useResult
$Res call({
 bool isLoading, bool isEnabled, String directoryPath, bool backupOnStartup, String retentionDaysText, BackupSettings savedSettings, bool isSaving, bool isBackingUp, String restoreFilePath, bool isRestoring, String? directoryError, String? retentionDaysError, BackupFailure? loadFailure, BackupFailure? actionFailure, String? infoMessage, String? warningMessage, String? restoreFileError, BackupFailure? restoreFailure, String? restoreInfoMessage, String? restoreWarningMessage, BackupRunStatus lastRunStatus, int externalTextRevision
});


$BackupSettingsCopyWith<$Res> get savedSettings;$BackupFailureCopyWith<$Res>? get loadFailure;$BackupFailureCopyWith<$Res>? get actionFailure;$BackupFailureCopyWith<$Res>? get restoreFailure;$BackupRunStatusCopyWith<$Res> get lastRunStatus;

}
/// @nodoc
class _$BackupSettingsStateCopyWithImpl<$Res>
    implements $BackupSettingsStateCopyWith<$Res> {
  _$BackupSettingsStateCopyWithImpl(this._self, this._then);

  final BackupSettingsState _self;
  final $Res Function(BackupSettingsState) _then;

/// Create a copy of BackupSettingsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isLoading = null,Object? isEnabled = null,Object? directoryPath = null,Object? backupOnStartup = null,Object? retentionDaysText = null,Object? savedSettings = null,Object? isSaving = null,Object? isBackingUp = null,Object? restoreFilePath = null,Object? isRestoring = null,Object? directoryError = freezed,Object? retentionDaysError = freezed,Object? loadFailure = freezed,Object? actionFailure = freezed,Object? infoMessage = freezed,Object? warningMessage = freezed,Object? restoreFileError = freezed,Object? restoreFailure = freezed,Object? restoreInfoMessage = freezed,Object? restoreWarningMessage = freezed,Object? lastRunStatus = null,Object? externalTextRevision = null,}) {
  return _then(BackupSettingsState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,isEnabled: null == isEnabled ? _self.isEnabled : isEnabled // ignore: cast_nullable_to_non_nullable
as bool,directoryPath: null == directoryPath ? _self.directoryPath : directoryPath // ignore: cast_nullable_to_non_nullable
as String,backupOnStartup: null == backupOnStartup ? _self.backupOnStartup : backupOnStartup // ignore: cast_nullable_to_non_nullable
as bool,retentionDaysText: null == retentionDaysText ? _self.retentionDaysText : retentionDaysText // ignore: cast_nullable_to_non_nullable
as String,savedSettings: null == savedSettings ? _self.savedSettings : savedSettings // ignore: cast_nullable_to_non_nullable
as BackupSettings,isSaving: null == isSaving ? _self.isSaving : isSaving // ignore: cast_nullable_to_non_nullable
as bool,isBackingUp: null == isBackingUp ? _self.isBackingUp : isBackingUp // ignore: cast_nullable_to_non_nullable
as bool,restoreFilePath: null == restoreFilePath ? _self.restoreFilePath : restoreFilePath // ignore: cast_nullable_to_non_nullable
as String,isRestoring: null == isRestoring ? _self.isRestoring : isRestoring // ignore: cast_nullable_to_non_nullable
as bool,directoryError: freezed == directoryError ? _self.directoryError : directoryError // ignore: cast_nullable_to_non_nullable
as String?,retentionDaysError: freezed == retentionDaysError ? _self.retentionDaysError : retentionDaysError // ignore: cast_nullable_to_non_nullable
as String?,loadFailure: freezed == loadFailure ? _self.loadFailure : loadFailure // ignore: cast_nullable_to_non_nullable
as BackupFailure?,actionFailure: freezed == actionFailure ? _self.actionFailure : actionFailure // ignore: cast_nullable_to_non_nullable
as BackupFailure?,infoMessage: freezed == infoMessage ? _self.infoMessage : infoMessage // ignore: cast_nullable_to_non_nullable
as String?,warningMessage: freezed == warningMessage ? _self.warningMessage : warningMessage // ignore: cast_nullable_to_non_nullable
as String?,restoreFileError: freezed == restoreFileError ? _self.restoreFileError : restoreFileError // ignore: cast_nullable_to_non_nullable
as String?,restoreFailure: freezed == restoreFailure ? _self.restoreFailure : restoreFailure // ignore: cast_nullable_to_non_nullable
as BackupFailure?,restoreInfoMessage: freezed == restoreInfoMessage ? _self.restoreInfoMessage : restoreInfoMessage // ignore: cast_nullable_to_non_nullable
as String?,restoreWarningMessage: freezed == restoreWarningMessage ? _self.restoreWarningMessage : restoreWarningMessage // ignore: cast_nullable_to_non_nullable
as String?,lastRunStatus: null == lastRunStatus ? _self.lastRunStatus : lastRunStatus // ignore: cast_nullable_to_non_nullable
as BackupRunStatus,externalTextRevision: null == externalTextRevision ? _self.externalTextRevision : externalTextRevision // ignore: cast_nullable_to_non_nullable
as int,
  ));
}
/// Create a copy of BackupSettingsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BackupSettingsCopyWith<$Res> get savedSettings {
  
  return $BackupSettingsCopyWith<$Res>(_self.savedSettings, (value) {
    return _then(_self.copyWith(savedSettings: value));
  });
}/// Create a copy of BackupSettingsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BackupFailureCopyWith<$Res>? get loadFailure {
    if (_self.loadFailure == null) {
    return null;
  }

  return $BackupFailureCopyWith<$Res>(_self.loadFailure!, (value) {
    return _then(_self.copyWith(loadFailure: value));
  });
}/// Create a copy of BackupSettingsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BackupFailureCopyWith<$Res>? get actionFailure {
    if (_self.actionFailure == null) {
    return null;
  }

  return $BackupFailureCopyWith<$Res>(_self.actionFailure!, (value) {
    return _then(_self.copyWith(actionFailure: value));
  });
}/// Create a copy of BackupSettingsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BackupFailureCopyWith<$Res>? get restoreFailure {
    if (_self.restoreFailure == null) {
    return null;
  }

  return $BackupFailureCopyWith<$Res>(_self.restoreFailure!, (value) {
    return _then(_self.copyWith(restoreFailure: value));
  });
}/// Create a copy of BackupSettingsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BackupRunStatusCopyWith<$Res> get lastRunStatus {
  
  return $BackupRunStatusCopyWith<$Res>(_self.lastRunStatus, (value) {
    return _then(_self.copyWith(lastRunStatus: value));
  });
}
}


/// Adds pattern-matching-related methods to [BackupSettingsState].
extension BackupSettingsStatePatterns on BackupSettingsState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BackupSettingsState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BackupSettingsState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BackupSettingsState value)  $default,){
final _that = this;
switch (_that) {
case _BackupSettingsState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BackupSettingsState value)?  $default,){
final _that = this;
switch (_that) {
case _BackupSettingsState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool isLoading,  bool isEnabled,  String directoryPath,  bool backupOnStartup,  String retentionDaysText,  BackupSettings savedSettings,  bool isSaving,  bool isBackingUp,  String restoreFilePath,  bool isRestoring,  String? directoryError,  String? retentionDaysError,  BackupFailure? loadFailure,  BackupFailure? actionFailure,  String? infoMessage,  String? warningMessage,  String? restoreFileError,  BackupFailure? restoreFailure,  String? restoreInfoMessage,  String? restoreWarningMessage,  BackupRunStatus lastRunStatus,  int externalTextRevision)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BackupSettingsState() when $default != null:
return $default(_that.isLoading,_that.isEnabled,_that.directoryPath,_that.backupOnStartup,_that.retentionDaysText,_that.savedSettings,_that.isSaving,_that.isBackingUp,_that.restoreFilePath,_that.isRestoring,_that.directoryError,_that.retentionDaysError,_that.loadFailure,_that.actionFailure,_that.infoMessage,_that.warningMessage,_that.restoreFileError,_that.restoreFailure,_that.restoreInfoMessage,_that.restoreWarningMessage,_that.lastRunStatus,_that.externalTextRevision);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool isLoading,  bool isEnabled,  String directoryPath,  bool backupOnStartup,  String retentionDaysText,  BackupSettings savedSettings,  bool isSaving,  bool isBackingUp,  String restoreFilePath,  bool isRestoring,  String? directoryError,  String? retentionDaysError,  BackupFailure? loadFailure,  BackupFailure? actionFailure,  String? infoMessage,  String? warningMessage,  String? restoreFileError,  BackupFailure? restoreFailure,  String? restoreInfoMessage,  String? restoreWarningMessage,  BackupRunStatus lastRunStatus,  int externalTextRevision)  $default,) {final _that = this;
switch (_that) {
case _BackupSettingsState():
return $default(_that.isLoading,_that.isEnabled,_that.directoryPath,_that.backupOnStartup,_that.retentionDaysText,_that.savedSettings,_that.isSaving,_that.isBackingUp,_that.restoreFilePath,_that.isRestoring,_that.directoryError,_that.retentionDaysError,_that.loadFailure,_that.actionFailure,_that.infoMessage,_that.warningMessage,_that.restoreFileError,_that.restoreFailure,_that.restoreInfoMessage,_that.restoreWarningMessage,_that.lastRunStatus,_that.externalTextRevision);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool isLoading,  bool isEnabled,  String directoryPath,  bool backupOnStartup,  String retentionDaysText,  BackupSettings savedSettings,  bool isSaving,  bool isBackingUp,  String restoreFilePath,  bool isRestoring,  String? directoryError,  String? retentionDaysError,  BackupFailure? loadFailure,  BackupFailure? actionFailure,  String? infoMessage,  String? warningMessage,  String? restoreFileError,  BackupFailure? restoreFailure,  String? restoreInfoMessage,  String? restoreWarningMessage,  BackupRunStatus lastRunStatus,  int externalTextRevision)?  $default,) {final _that = this;
switch (_that) {
case _BackupSettingsState() when $default != null:
return $default(_that.isLoading,_that.isEnabled,_that.directoryPath,_that.backupOnStartup,_that.retentionDaysText,_that.savedSettings,_that.isSaving,_that.isBackingUp,_that.restoreFilePath,_that.isRestoring,_that.directoryError,_that.retentionDaysError,_that.loadFailure,_that.actionFailure,_that.infoMessage,_that.warningMessage,_that.restoreFileError,_that.restoreFailure,_that.restoreInfoMessage,_that.restoreWarningMessage,_that.lastRunStatus,_that.externalTextRevision);case _:
  return null;

}
}

}

/// @nodoc


class _BackupSettingsState extends BackupSettingsState {
  const _BackupSettingsState({this.isLoading = true, this.isEnabled = false, this.directoryPath = '', this.backupOnStartup = false, this.retentionDaysText = '30', this.savedSettings = BackupSettings.defaults, this.isSaving = false, this.isBackingUp = false, this.restoreFilePath = '', this.isRestoring = false, this.directoryError, this.retentionDaysError, this.loadFailure, this.actionFailure, this.infoMessage, this.warningMessage, this.restoreFileError, this.restoreFailure, this.restoreInfoMessage, this.restoreWarningMessage, this.lastRunStatus = const BackupRunStatus.idle(), this.externalTextRevision = 0}): super._();
  

@override@JsonKey() final  bool isLoading;
@override@JsonKey() final  bool isEnabled;
@override@JsonKey() final  String directoryPath;
@override@JsonKey() final  bool backupOnStartup;
@override@JsonKey() final  String retentionDaysText;
@override@JsonKey() final  BackupSettings savedSettings;
@override@JsonKey() final  bool isSaving;
@override@JsonKey() final  bool isBackingUp;
@override@JsonKey() final  String restoreFilePath;
@override@JsonKey() final  bool isRestoring;
@override final  String? directoryError;
@override final  String? retentionDaysError;
@override final  BackupFailure? loadFailure;
@override final  BackupFailure? actionFailure;
@override final  String? infoMessage;
@override final  String? warningMessage;
@override final  String? restoreFileError;
@override final  BackupFailure? restoreFailure;
@override final  String? restoreInfoMessage;
@override final  String? restoreWarningMessage;
@override@JsonKey() final  BackupRunStatus lastRunStatus;
@override@JsonKey() final  int externalTextRevision;

/// Create a copy of BackupSettingsState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BackupSettingsStateCopyWith<_BackupSettingsState> get copyWith => __$BackupSettingsStateCopyWithImpl<_BackupSettingsState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BackupSettingsState&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.isEnabled, isEnabled) || other.isEnabled == isEnabled)&&(identical(other.directoryPath, directoryPath) || other.directoryPath == directoryPath)&&(identical(other.backupOnStartup, backupOnStartup) || other.backupOnStartup == backupOnStartup)&&(identical(other.retentionDaysText, retentionDaysText) || other.retentionDaysText == retentionDaysText)&&(identical(other.savedSettings, savedSettings) || other.savedSettings == savedSettings)&&(identical(other.isSaving, isSaving) || other.isSaving == isSaving)&&(identical(other.isBackingUp, isBackingUp) || other.isBackingUp == isBackingUp)&&(identical(other.restoreFilePath, restoreFilePath) || other.restoreFilePath == restoreFilePath)&&(identical(other.isRestoring, isRestoring) || other.isRestoring == isRestoring)&&(identical(other.directoryError, directoryError) || other.directoryError == directoryError)&&(identical(other.retentionDaysError, retentionDaysError) || other.retentionDaysError == retentionDaysError)&&(identical(other.loadFailure, loadFailure) || other.loadFailure == loadFailure)&&(identical(other.actionFailure, actionFailure) || other.actionFailure == actionFailure)&&(identical(other.infoMessage, infoMessage) || other.infoMessage == infoMessage)&&(identical(other.warningMessage, warningMessage) || other.warningMessage == warningMessage)&&(identical(other.restoreFileError, restoreFileError) || other.restoreFileError == restoreFileError)&&(identical(other.restoreFailure, restoreFailure) || other.restoreFailure == restoreFailure)&&(identical(other.restoreInfoMessage, restoreInfoMessage) || other.restoreInfoMessage == restoreInfoMessage)&&(identical(other.restoreWarningMessage, restoreWarningMessage) || other.restoreWarningMessage == restoreWarningMessage)&&(identical(other.lastRunStatus, lastRunStatus) || other.lastRunStatus == lastRunStatus)&&(identical(other.externalTextRevision, externalTextRevision) || other.externalTextRevision == externalTextRevision));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,isLoading,isEnabled,directoryPath,backupOnStartup,retentionDaysText,savedSettings,isSaving,isBackingUp,restoreFilePath,isRestoring,directoryError,retentionDaysError,loadFailure,actionFailure,infoMessage,warningMessage,restoreFileError,restoreFailure,restoreInfoMessage,restoreWarningMessage,lastRunStatus,externalTextRevision]);
}

@override
String toString() {
    return 'BackupSettingsState(isLoading: $isLoading, isEnabled: $isEnabled, directoryPath: $directoryPath, backupOnStartup: $backupOnStartup, retentionDaysText: $retentionDaysText, savedSettings: $savedSettings, isSaving: $isSaving, isBackingUp: $isBackingUp, restoreFilePath: $restoreFilePath, isRestoring: $isRestoring, directoryError: $directoryError, retentionDaysError: $retentionDaysError, loadFailure: $loadFailure, actionFailure: $actionFailure, infoMessage: $infoMessage, warningMessage: $warningMessage, restoreFileError: $restoreFileError, restoreFailure: $restoreFailure, restoreInfoMessage: $restoreInfoMessage, restoreWarningMessage: $restoreWarningMessage, lastRunStatus: $lastRunStatus, externalTextRevision: $externalTextRevision)';
}


}

/// @nodoc
abstract mixin class _$BackupSettingsStateCopyWith<$Res> implements $BackupSettingsStateCopyWith<$Res> {
  factory _$BackupSettingsStateCopyWith(_BackupSettingsState value, $Res Function(_BackupSettingsState) _then) = __$BackupSettingsStateCopyWithImpl;
@override @useResult
$Res call({
 bool isLoading, bool isEnabled, String directoryPath, bool backupOnStartup, String retentionDaysText, BackupSettings savedSettings, bool isSaving, bool isBackingUp, String restoreFilePath, bool isRestoring, String? directoryError, String? retentionDaysError, BackupFailure? loadFailure, BackupFailure? actionFailure, String? infoMessage, String? warningMessage, String? restoreFileError, BackupFailure? restoreFailure, String? restoreInfoMessage, String? restoreWarningMessage, BackupRunStatus lastRunStatus, int externalTextRevision
});


@override $BackupSettingsCopyWith<$Res> get savedSettings;@override $BackupFailureCopyWith<$Res>? get loadFailure;@override $BackupFailureCopyWith<$Res>? get actionFailure;@override $BackupFailureCopyWith<$Res>? get restoreFailure;@override $BackupRunStatusCopyWith<$Res> get lastRunStatus;

}
/// @nodoc
class __$BackupSettingsStateCopyWithImpl<$Res>
    implements _$BackupSettingsStateCopyWith<$Res> {
  __$BackupSettingsStateCopyWithImpl(this._self, this._then);

  final _BackupSettingsState _self;
  final $Res Function(_BackupSettingsState) _then;

/// Create a copy of BackupSettingsState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isLoading = null,Object? isEnabled = null,Object? directoryPath = null,Object? backupOnStartup = null,Object? retentionDaysText = null,Object? savedSettings = null,Object? isSaving = null,Object? isBackingUp = null,Object? restoreFilePath = null,Object? isRestoring = null,Object? directoryError = freezed,Object? retentionDaysError = freezed,Object? loadFailure = freezed,Object? actionFailure = freezed,Object? infoMessage = freezed,Object? warningMessage = freezed,Object? restoreFileError = freezed,Object? restoreFailure = freezed,Object? restoreInfoMessage = freezed,Object? restoreWarningMessage = freezed,Object? lastRunStatus = null,Object? externalTextRevision = null,}) {
  return _then(_BackupSettingsState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,isEnabled: null == isEnabled ? _self.isEnabled : isEnabled // ignore: cast_nullable_to_non_nullable
as bool,directoryPath: null == directoryPath ? _self.directoryPath : directoryPath // ignore: cast_nullable_to_non_nullable
as String,backupOnStartup: null == backupOnStartup ? _self.backupOnStartup : backupOnStartup // ignore: cast_nullable_to_non_nullable
as bool,retentionDaysText: null == retentionDaysText ? _self.retentionDaysText : retentionDaysText // ignore: cast_nullable_to_non_nullable
as String,savedSettings: null == savedSettings ? _self.savedSettings : savedSettings // ignore: cast_nullable_to_non_nullable
as BackupSettings,isSaving: null == isSaving ? _self.isSaving : isSaving // ignore: cast_nullable_to_non_nullable
as bool,isBackingUp: null == isBackingUp ? _self.isBackingUp : isBackingUp // ignore: cast_nullable_to_non_nullable
as bool,restoreFilePath: null == restoreFilePath ? _self.restoreFilePath : restoreFilePath // ignore: cast_nullable_to_non_nullable
as String,isRestoring: null == isRestoring ? _self.isRestoring : isRestoring // ignore: cast_nullable_to_non_nullable
as bool,directoryError: freezed == directoryError ? _self.directoryError : directoryError // ignore: cast_nullable_to_non_nullable
as String?,retentionDaysError: freezed == retentionDaysError ? _self.retentionDaysError : retentionDaysError // ignore: cast_nullable_to_non_nullable
as String?,loadFailure: freezed == loadFailure ? _self.loadFailure : loadFailure // ignore: cast_nullable_to_non_nullable
as BackupFailure?,actionFailure: freezed == actionFailure ? _self.actionFailure : actionFailure // ignore: cast_nullable_to_non_nullable
as BackupFailure?,infoMessage: freezed == infoMessage ? _self.infoMessage : infoMessage // ignore: cast_nullable_to_non_nullable
as String?,warningMessage: freezed == warningMessage ? _self.warningMessage : warningMessage // ignore: cast_nullable_to_non_nullable
as String?,restoreFileError: freezed == restoreFileError ? _self.restoreFileError : restoreFileError // ignore: cast_nullable_to_non_nullable
as String?,restoreFailure: freezed == restoreFailure ? _self.restoreFailure : restoreFailure // ignore: cast_nullable_to_non_nullable
as BackupFailure?,restoreInfoMessage: freezed == restoreInfoMessage ? _self.restoreInfoMessage : restoreInfoMessage // ignore: cast_nullable_to_non_nullable
as String?,restoreWarningMessage: freezed == restoreWarningMessage ? _self.restoreWarningMessage : restoreWarningMessage // ignore: cast_nullable_to_non_nullable
as String?,lastRunStatus: null == lastRunStatus ? _self.lastRunStatus : lastRunStatus // ignore: cast_nullable_to_non_nullable
as BackupRunStatus,externalTextRevision: null == externalTextRevision ? _self.externalTextRevision : externalTextRevision // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

/// Create a copy of BackupSettingsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BackupSettingsCopyWith<$Res> get savedSettings {
  
  return $BackupSettingsCopyWith<$Res>(_self.savedSettings, (value) {
    return _then(_self.copyWith(savedSettings: value));
  });
}/// Create a copy of BackupSettingsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BackupFailureCopyWith<$Res>? get loadFailure {
    if (_self.loadFailure == null) {
    return null;
  }

  return $BackupFailureCopyWith<$Res>(_self.loadFailure!, (value) {
    return _then(_self.copyWith(loadFailure: value));
  });
}/// Create a copy of BackupSettingsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BackupFailureCopyWith<$Res>? get actionFailure {
    if (_self.actionFailure == null) {
    return null;
  }

  return $BackupFailureCopyWith<$Res>(_self.actionFailure!, (value) {
    return _then(_self.copyWith(actionFailure: value));
  });
}/// Create a copy of BackupSettingsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BackupFailureCopyWith<$Res>? get restoreFailure {
    if (_self.restoreFailure == null) {
    return null;
  }

  return $BackupFailureCopyWith<$Res>(_self.restoreFailure!, (value) {
    return _then(_self.copyWith(restoreFailure: value));
  });
}/// Create a copy of BackupSettingsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BackupRunStatusCopyWith<$Res> get lastRunStatus {
  
  return $BackupRunStatusCopyWith<$Res>(_self.lastRunStatus, (value) {
    return _then(_self.copyWith(lastRunStatus: value));
  });
}
}

// dart format on
