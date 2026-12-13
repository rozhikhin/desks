// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'user_preferences_cubit.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$UserPreferencesState {

 bool get isLoading; bool get showTodayBoard; bool get isSaving; SettingsFailure? get failure;
/// Create a copy of UserPreferencesState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UserPreferencesStateCopyWith<UserPreferencesState> get copyWith => _$UserPreferencesStateCopyWithImpl<UserPreferencesState>(this as UserPreferencesState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as UserPreferencesState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UserPreferencesState&&(identical(other.isLoading, _this.isLoading) || other.isLoading == _this.isLoading)&&(identical(other.showTodayBoard, _this.showTodayBoard) || other.showTodayBoard == _this.showTodayBoard)&&(identical(other.isSaving, _this.isSaving) || other.isSaving == _this.isSaving)&&(identical(other.failure, _this.failure) || other.failure == _this.failure));
}


@override
int get hashCode {
  final _this = this as UserPreferencesState;
  return Object.hash(runtimeType,_this.isLoading,_this.showTodayBoard,_this.isSaving,_this.failure);
}

@override
String toString() {
  final _this = this as UserPreferencesState;
  return 'UserPreferencesState(isLoading: ${_this.isLoading}, showTodayBoard: ${_this.showTodayBoard}, isSaving: ${_this.isSaving}, failure: ${_this.failure})';
}


}

/// @nodoc
abstract mixin class $UserPreferencesStateCopyWith<$Res>  {
  factory $UserPreferencesStateCopyWith(UserPreferencesState value, $Res Function(UserPreferencesState) _then) = _$UserPreferencesStateCopyWithImpl;
@useResult
$Res call({
 bool isLoading, bool showTodayBoard, bool isSaving, SettingsFailure? failure
});


$SettingsFailureCopyWith<$Res>? get failure;

}
/// @nodoc
class _$UserPreferencesStateCopyWithImpl<$Res>
    implements $UserPreferencesStateCopyWith<$Res> {
  _$UserPreferencesStateCopyWithImpl(this._self, this._then);

  final UserPreferencesState _self;
  final $Res Function(UserPreferencesState) _then;

/// Create a copy of UserPreferencesState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isLoading = null,Object? showTodayBoard = null,Object? isSaving = null,Object? failure = freezed,}) {
  return _then(UserPreferencesState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,showTodayBoard: null == showTodayBoard ? _self.showTodayBoard : showTodayBoard // ignore: cast_nullable_to_non_nullable
as bool,isSaving: null == isSaving ? _self.isSaving : isSaving // ignore: cast_nullable_to_non_nullable
as bool,failure: freezed == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as SettingsFailure?,
  ));
}
/// Create a copy of UserPreferencesState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SettingsFailureCopyWith<$Res>? get failure {
    if (_self.failure == null) {
    return null;
  }

  return $SettingsFailureCopyWith<$Res>(_self.failure!, (value) {
    return _then(_self.copyWith(failure: value));
  });
}
}


/// Adds pattern-matching-related methods to [UserPreferencesState].
extension UserPreferencesStatePatterns on UserPreferencesState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UserPreferencesState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UserPreferencesState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UserPreferencesState value)  $default,){
final _that = this;
switch (_that) {
case _UserPreferencesState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UserPreferencesState value)?  $default,){
final _that = this;
switch (_that) {
case _UserPreferencesState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool isLoading,  bool showTodayBoard,  bool isSaving,  SettingsFailure? failure)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UserPreferencesState() when $default != null:
return $default(_that.isLoading,_that.showTodayBoard,_that.isSaving,_that.failure);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool isLoading,  bool showTodayBoard,  bool isSaving,  SettingsFailure? failure)  $default,) {final _that = this;
switch (_that) {
case _UserPreferencesState():
return $default(_that.isLoading,_that.showTodayBoard,_that.isSaving,_that.failure);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool isLoading,  bool showTodayBoard,  bool isSaving,  SettingsFailure? failure)?  $default,) {final _that = this;
switch (_that) {
case _UserPreferencesState() when $default != null:
return $default(_that.isLoading,_that.showTodayBoard,_that.isSaving,_that.failure);case _:
  return null;

}
}

}

/// @nodoc


class _UserPreferencesState implements UserPreferencesState {
  const _UserPreferencesState({this.isLoading = true, this.showTodayBoard = false, this.isSaving = false, this.failure});
  

@override@JsonKey() final  bool isLoading;
@override@JsonKey() final  bool showTodayBoard;
@override@JsonKey() final  bool isSaving;
@override final  SettingsFailure? failure;

/// Create a copy of UserPreferencesState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UserPreferencesStateCopyWith<_UserPreferencesState> get copyWith => __$UserPreferencesStateCopyWithImpl<_UserPreferencesState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _UserPreferencesState&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.showTodayBoard, showTodayBoard) || other.showTodayBoard == showTodayBoard)&&(identical(other.isSaving, isSaving) || other.isSaving == isSaving)&&(identical(other.failure, failure) || other.failure == failure));
}


@override
int get hashCode {
    return Object.hash(runtimeType,isLoading,showTodayBoard,isSaving,failure);
}

@override
String toString() {
    return 'UserPreferencesState(isLoading: $isLoading, showTodayBoard: $showTodayBoard, isSaving: $isSaving, failure: $failure)';
}


}

/// @nodoc
abstract mixin class _$UserPreferencesStateCopyWith<$Res> implements $UserPreferencesStateCopyWith<$Res> {
  factory _$UserPreferencesStateCopyWith(_UserPreferencesState value, $Res Function(_UserPreferencesState) _then) = __$UserPreferencesStateCopyWithImpl;
@override @useResult
$Res call({
 bool isLoading, bool showTodayBoard, bool isSaving, SettingsFailure? failure
});


@override $SettingsFailureCopyWith<$Res>? get failure;

}
/// @nodoc
class __$UserPreferencesStateCopyWithImpl<$Res>
    implements _$UserPreferencesStateCopyWith<$Res> {
  __$UserPreferencesStateCopyWithImpl(this._self, this._then);

  final _UserPreferencesState _self;
  final $Res Function(_UserPreferencesState) _then;

/// Create a copy of UserPreferencesState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isLoading = null,Object? showTodayBoard = null,Object? isSaving = null,Object? failure = freezed,}) {
  return _then(_UserPreferencesState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,showTodayBoard: null == showTodayBoard ? _self.showTodayBoard : showTodayBoard // ignore: cast_nullable_to_non_nullable
as bool,isSaving: null == isSaving ? _self.isSaving : isSaving // ignore: cast_nullable_to_non_nullable
as bool,failure: freezed == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as SettingsFailure?,
  ));
}

/// Create a copy of UserPreferencesState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SettingsFailureCopyWith<$Res>? get failure {
    if (_self.failure == null) {
    return null;
  }

  return $SettingsFailureCopyWith<$Res>(_self.failure!, (value) {
    return _then(_self.copyWith(failure: value));
  });
}
}

// dart format on
