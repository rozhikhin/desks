// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'today_board_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TodayBoardState {

 bool get isLoading; bool get isDisabled; TodayBoard? get board; KanbanFailure? get loadFailure; SettingsFailure? get preferencesFailure;
/// Create a copy of TodayBoardState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TodayBoardStateCopyWith<TodayBoardState> get copyWith => _$TodayBoardStateCopyWithImpl<TodayBoardState>(this as TodayBoardState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TodayBoardState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TodayBoardState&&(identical(other.isLoading, _this.isLoading) || other.isLoading == _this.isLoading)&&(identical(other.isDisabled, _this.isDisabled) || other.isDisabled == _this.isDisabled)&&(identical(other.board, _this.board) || other.board == _this.board)&&(identical(other.loadFailure, _this.loadFailure) || other.loadFailure == _this.loadFailure)&&(identical(other.preferencesFailure, _this.preferencesFailure) || other.preferencesFailure == _this.preferencesFailure));
}


@override
int get hashCode {
  final _this = this as TodayBoardState;
  return Object.hash(runtimeType,_this.isLoading,_this.isDisabled,_this.board,_this.loadFailure,_this.preferencesFailure);
}

@override
String toString() {
  final _this = this as TodayBoardState;
  return 'TodayBoardState(isLoading: ${_this.isLoading}, isDisabled: ${_this.isDisabled}, board: ${_this.board}, loadFailure: ${_this.loadFailure}, preferencesFailure: ${_this.preferencesFailure})';
}


}

/// @nodoc
abstract mixin class $TodayBoardStateCopyWith<$Res>  {
  factory $TodayBoardStateCopyWith(TodayBoardState value, $Res Function(TodayBoardState) _then) = _$TodayBoardStateCopyWithImpl;
@useResult
$Res call({
 bool isLoading, bool isDisabled, TodayBoard? board, KanbanFailure? loadFailure, SettingsFailure? preferencesFailure
});


$TodayBoardCopyWith<$Res>? get board;$KanbanFailureCopyWith<$Res>? get loadFailure;$SettingsFailureCopyWith<$Res>? get preferencesFailure;

}
/// @nodoc
class _$TodayBoardStateCopyWithImpl<$Res>
    implements $TodayBoardStateCopyWith<$Res> {
  _$TodayBoardStateCopyWithImpl(this._self, this._then);

  final TodayBoardState _self;
  final $Res Function(TodayBoardState) _then;

/// Create a copy of TodayBoardState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isLoading = null,Object? isDisabled = null,Object? board = freezed,Object? loadFailure = freezed,Object? preferencesFailure = freezed,}) {
  return _then(TodayBoardState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,isDisabled: null == isDisabled ? _self.isDisabled : isDisabled // ignore: cast_nullable_to_non_nullable
as bool,board: freezed == board ? _self.board : board // ignore: cast_nullable_to_non_nullable
as TodayBoard?,loadFailure: freezed == loadFailure ? _self.loadFailure : loadFailure // ignore: cast_nullable_to_non_nullable
as KanbanFailure?,preferencesFailure: freezed == preferencesFailure ? _self.preferencesFailure : preferencesFailure // ignore: cast_nullable_to_non_nullable
as SettingsFailure?,
  ));
}
/// Create a copy of TodayBoardState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TodayBoardCopyWith<$Res>? get board {
    if (_self.board == null) {
    return null;
  }

  return $TodayBoardCopyWith<$Res>(_self.board!, (value) {
    return _then(_self.copyWith(board: value));
  });
}/// Create a copy of TodayBoardState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$KanbanFailureCopyWith<$Res>? get loadFailure {
    if (_self.loadFailure == null) {
    return null;
  }

  return $KanbanFailureCopyWith<$Res>(_self.loadFailure!, (value) {
    return _then(_self.copyWith(loadFailure: value));
  });
}/// Create a copy of TodayBoardState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SettingsFailureCopyWith<$Res>? get preferencesFailure {
    if (_self.preferencesFailure == null) {
    return null;
  }

  return $SettingsFailureCopyWith<$Res>(_self.preferencesFailure!, (value) {
    return _then(_self.copyWith(preferencesFailure: value));
  });
}
}


/// Adds pattern-matching-related methods to [TodayBoardState].
extension TodayBoardStatePatterns on TodayBoardState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TodayBoardState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TodayBoardState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TodayBoardState value)  $default,){
final _that = this;
switch (_that) {
case _TodayBoardState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TodayBoardState value)?  $default,){
final _that = this;
switch (_that) {
case _TodayBoardState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool isLoading,  bool isDisabled,  TodayBoard? board,  KanbanFailure? loadFailure,  SettingsFailure? preferencesFailure)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TodayBoardState() when $default != null:
return $default(_that.isLoading,_that.isDisabled,_that.board,_that.loadFailure,_that.preferencesFailure);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool isLoading,  bool isDisabled,  TodayBoard? board,  KanbanFailure? loadFailure,  SettingsFailure? preferencesFailure)  $default,) {final _that = this;
switch (_that) {
case _TodayBoardState():
return $default(_that.isLoading,_that.isDisabled,_that.board,_that.loadFailure,_that.preferencesFailure);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool isLoading,  bool isDisabled,  TodayBoard? board,  KanbanFailure? loadFailure,  SettingsFailure? preferencesFailure)?  $default,) {final _that = this;
switch (_that) {
case _TodayBoardState() when $default != null:
return $default(_that.isLoading,_that.isDisabled,_that.board,_that.loadFailure,_that.preferencesFailure);case _:
  return null;

}
}

}

/// @nodoc


class _TodayBoardState implements TodayBoardState {
  const _TodayBoardState({this.isLoading = true, this.isDisabled = false, this.board, this.loadFailure, this.preferencesFailure});
  

@override@JsonKey() final  bool isLoading;
@override@JsonKey() final  bool isDisabled;
@override final  TodayBoard? board;
@override final  KanbanFailure? loadFailure;
@override final  SettingsFailure? preferencesFailure;

/// Create a copy of TodayBoardState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TodayBoardStateCopyWith<_TodayBoardState> get copyWith => __$TodayBoardStateCopyWithImpl<_TodayBoardState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TodayBoardState&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.isDisabled, isDisabled) || other.isDisabled == isDisabled)&&(identical(other.board, board) || other.board == board)&&(identical(other.loadFailure, loadFailure) || other.loadFailure == loadFailure)&&(identical(other.preferencesFailure, preferencesFailure) || other.preferencesFailure == preferencesFailure));
}


@override
int get hashCode {
    return Object.hash(runtimeType,isLoading,isDisabled,board,loadFailure,preferencesFailure);
}

@override
String toString() {
    return 'TodayBoardState(isLoading: $isLoading, isDisabled: $isDisabled, board: $board, loadFailure: $loadFailure, preferencesFailure: $preferencesFailure)';
}


}

/// @nodoc
abstract mixin class _$TodayBoardStateCopyWith<$Res> implements $TodayBoardStateCopyWith<$Res> {
  factory _$TodayBoardStateCopyWith(_TodayBoardState value, $Res Function(_TodayBoardState) _then) = __$TodayBoardStateCopyWithImpl;
@override @useResult
$Res call({
 bool isLoading, bool isDisabled, TodayBoard? board, KanbanFailure? loadFailure, SettingsFailure? preferencesFailure
});


@override $TodayBoardCopyWith<$Res>? get board;@override $KanbanFailureCopyWith<$Res>? get loadFailure;@override $SettingsFailureCopyWith<$Res>? get preferencesFailure;

}
/// @nodoc
class __$TodayBoardStateCopyWithImpl<$Res>
    implements _$TodayBoardStateCopyWith<$Res> {
  __$TodayBoardStateCopyWithImpl(this._self, this._then);

  final _TodayBoardState _self;
  final $Res Function(_TodayBoardState) _then;

/// Create a copy of TodayBoardState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isLoading = null,Object? isDisabled = null,Object? board = freezed,Object? loadFailure = freezed,Object? preferencesFailure = freezed,}) {
  return _then(_TodayBoardState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,isDisabled: null == isDisabled ? _self.isDisabled : isDisabled // ignore: cast_nullable_to_non_nullable
as bool,board: freezed == board ? _self.board : board // ignore: cast_nullable_to_non_nullable
as TodayBoard?,loadFailure: freezed == loadFailure ? _self.loadFailure : loadFailure // ignore: cast_nullable_to_non_nullable
as KanbanFailure?,preferencesFailure: freezed == preferencesFailure ? _self.preferencesFailure : preferencesFailure // ignore: cast_nullable_to_non_nullable
as SettingsFailure?,
  ));
}

/// Create a copy of TodayBoardState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TodayBoardCopyWith<$Res>? get board {
    if (_self.board == null) {
    return null;
  }

  return $TodayBoardCopyWith<$Res>(_self.board!, (value) {
    return _then(_self.copyWith(board: value));
  });
}/// Create a copy of TodayBoardState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$KanbanFailureCopyWith<$Res>? get loadFailure {
    if (_self.loadFailure == null) {
    return null;
  }

  return $KanbanFailureCopyWith<$Res>(_self.loadFailure!, (value) {
    return _then(_self.copyWith(loadFailure: value));
  });
}/// Create a copy of TodayBoardState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SettingsFailureCopyWith<$Res>? get preferencesFailure {
    if (_self.preferencesFailure == null) {
    return null;
  }

  return $SettingsFailureCopyWith<$Res>(_self.preferencesFailure!, (value) {
    return _then(_self.copyWith(preferencesFailure: value));
  });
}
}

// dart format on
