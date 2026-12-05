// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'boards_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BoardsState {

 bool get isLoading; List<Board> get boards; KanbanFailure? get loadFailure; bool get isSubmitting; KanbanFailure? get submitFailure; int get createdNonce;
/// Create a copy of BoardsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardsStateCopyWith<BoardsState> get copyWith => _$BoardsStateCopyWithImpl<BoardsState>(this as BoardsState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BoardsState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardsState&&(identical(other.isLoading, _this.isLoading) || other.isLoading == _this.isLoading)&&const DeepCollectionEquality().equals(other.boards, _this.boards)&&(identical(other.loadFailure, _this.loadFailure) || other.loadFailure == _this.loadFailure)&&(identical(other.isSubmitting, _this.isSubmitting) || other.isSubmitting == _this.isSubmitting)&&(identical(other.submitFailure, _this.submitFailure) || other.submitFailure == _this.submitFailure)&&(identical(other.createdNonce, _this.createdNonce) || other.createdNonce == _this.createdNonce));
}


@override
int get hashCode {
  final _this = this as BoardsState;
  return Object.hash(runtimeType,_this.isLoading,const DeepCollectionEquality().hash(_this.boards),_this.loadFailure,_this.isSubmitting,_this.submitFailure,_this.createdNonce);
}

@override
String toString() {
  final _this = this as BoardsState;
  return 'BoardsState(isLoading: ${_this.isLoading}, boards: ${_this.boards}, loadFailure: ${_this.loadFailure}, isSubmitting: ${_this.isSubmitting}, submitFailure: ${_this.submitFailure}, createdNonce: ${_this.createdNonce})';
}


}

/// @nodoc
abstract mixin class $BoardsStateCopyWith<$Res>  {
  factory $BoardsStateCopyWith(BoardsState value, $Res Function(BoardsState) _then) = _$BoardsStateCopyWithImpl;
@useResult
$Res call({
 bool isLoading, List<Board> boards, KanbanFailure? loadFailure, bool isSubmitting, KanbanFailure? submitFailure, int createdNonce
});


$KanbanFailureCopyWith<$Res>? get loadFailure;$KanbanFailureCopyWith<$Res>? get submitFailure;

}
/// @nodoc
class _$BoardsStateCopyWithImpl<$Res>
    implements $BoardsStateCopyWith<$Res> {
  _$BoardsStateCopyWithImpl(this._self, this._then);

  final BoardsState _self;
  final $Res Function(BoardsState) _then;

/// Create a copy of BoardsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isLoading = null,Object? boards = null,Object? loadFailure = freezed,Object? isSubmitting = null,Object? submitFailure = freezed,Object? createdNonce = null,}) {
  return _then(BoardsState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,boards: null == boards ? _self.boards : boards // ignore: cast_nullable_to_non_nullable
as List<Board>,loadFailure: freezed == loadFailure ? _self.loadFailure : loadFailure // ignore: cast_nullable_to_non_nullable
as KanbanFailure?,isSubmitting: null == isSubmitting ? _self.isSubmitting : isSubmitting // ignore: cast_nullable_to_non_nullable
as bool,submitFailure: freezed == submitFailure ? _self.submitFailure : submitFailure // ignore: cast_nullable_to_non_nullable
as KanbanFailure?,createdNonce: null == createdNonce ? _self.createdNonce : createdNonce // ignore: cast_nullable_to_non_nullable
as int,
  ));
}
/// Create a copy of BoardsState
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
}/// Create a copy of BoardsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$KanbanFailureCopyWith<$Res>? get submitFailure {
    if (_self.submitFailure == null) {
    return null;
  }

  return $KanbanFailureCopyWith<$Res>(_self.submitFailure!, (value) {
    return _then(_self.copyWith(submitFailure: value));
  });
}
}


/// Adds pattern-matching-related methods to [BoardsState].
extension BoardsStatePatterns on BoardsState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BoardsState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BoardsState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BoardsState value)  $default,){
final _that = this;
switch (_that) {
case _BoardsState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BoardsState value)?  $default,){
final _that = this;
switch (_that) {
case _BoardsState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool isLoading,  List<Board> boards,  KanbanFailure? loadFailure,  bool isSubmitting,  KanbanFailure? submitFailure,  int createdNonce)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BoardsState() when $default != null:
return $default(_that.isLoading,_that.boards,_that.loadFailure,_that.isSubmitting,_that.submitFailure,_that.createdNonce);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool isLoading,  List<Board> boards,  KanbanFailure? loadFailure,  bool isSubmitting,  KanbanFailure? submitFailure,  int createdNonce)  $default,) {final _that = this;
switch (_that) {
case _BoardsState():
return $default(_that.isLoading,_that.boards,_that.loadFailure,_that.isSubmitting,_that.submitFailure,_that.createdNonce);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool isLoading,  List<Board> boards,  KanbanFailure? loadFailure,  bool isSubmitting,  KanbanFailure? submitFailure,  int createdNonce)?  $default,) {final _that = this;
switch (_that) {
case _BoardsState() when $default != null:
return $default(_that.isLoading,_that.boards,_that.loadFailure,_that.isSubmitting,_that.submitFailure,_that.createdNonce);case _:
  return null;

}
}

}

/// @nodoc


class _BoardsState implements BoardsState {
  const _BoardsState({this.isLoading = true,  List<Board> boards = const <Board>[], this.loadFailure, this.isSubmitting = false, this.submitFailure, this.createdNonce = 0}): _boards = boards;
  

@override@JsonKey() final  bool isLoading;
 final  List<Board> _boards;
@override@JsonKey() List<Board> get boards {
  if (_boards is EqualUnmodifiableListView) return _boards;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_boards);
}

@override final  KanbanFailure? loadFailure;
@override@JsonKey() final  bool isSubmitting;
@override final  KanbanFailure? submitFailure;
@override@JsonKey() final  int createdNonce;

/// Create a copy of BoardsState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BoardsStateCopyWith<_BoardsState> get copyWith => __$BoardsStateCopyWithImpl<_BoardsState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BoardsState&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&const DeepCollectionEquality().equals(other.boards, _boards)&&(identical(other.loadFailure, loadFailure) || other.loadFailure == loadFailure)&&(identical(other.isSubmitting, isSubmitting) || other.isSubmitting == isSubmitting)&&(identical(other.submitFailure, submitFailure) || other.submitFailure == submitFailure)&&(identical(other.createdNonce, createdNonce) || other.createdNonce == createdNonce));
}


@override
int get hashCode {
    return Object.hash(runtimeType,isLoading,const DeepCollectionEquality().hash(_boards),loadFailure,isSubmitting,submitFailure,createdNonce);
}

@override
String toString() {
    return 'BoardsState(isLoading: $isLoading, boards: $boards, loadFailure: $loadFailure, isSubmitting: $isSubmitting, submitFailure: $submitFailure, createdNonce: $createdNonce)';
}


}

/// @nodoc
abstract mixin class _$BoardsStateCopyWith<$Res> implements $BoardsStateCopyWith<$Res> {
  factory _$BoardsStateCopyWith(_BoardsState value, $Res Function(_BoardsState) _then) = __$BoardsStateCopyWithImpl;
@override @useResult
$Res call({
 bool isLoading, List<Board> boards, KanbanFailure? loadFailure, bool isSubmitting, KanbanFailure? submitFailure, int createdNonce
});


@override $KanbanFailureCopyWith<$Res>? get loadFailure;@override $KanbanFailureCopyWith<$Res>? get submitFailure;

}
/// @nodoc
class __$BoardsStateCopyWithImpl<$Res>
    implements _$BoardsStateCopyWith<$Res> {
  __$BoardsStateCopyWithImpl(this._self, this._then);

  final _BoardsState _self;
  final $Res Function(_BoardsState) _then;

/// Create a copy of BoardsState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isLoading = null,Object? boards = null,Object? loadFailure = freezed,Object? isSubmitting = null,Object? submitFailure = freezed,Object? createdNonce = null,}) {
  return _then(_BoardsState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,boards: null == boards ? _self._boards : boards // ignore: cast_nullable_to_non_nullable
as List<Board>,loadFailure: freezed == loadFailure ? _self.loadFailure : loadFailure // ignore: cast_nullable_to_non_nullable
as KanbanFailure?,isSubmitting: null == isSubmitting ? _self.isSubmitting : isSubmitting // ignore: cast_nullable_to_non_nullable
as bool,submitFailure: freezed == submitFailure ? _self.submitFailure : submitFailure // ignore: cast_nullable_to_non_nullable
as KanbanFailure?,createdNonce: null == createdNonce ? _self.createdNonce : createdNonce // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

/// Create a copy of BoardsState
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
}/// Create a copy of BoardsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$KanbanFailureCopyWith<$Res>? get submitFailure {
    if (_self.submitFailure == null) {
    return null;
  }

  return $KanbanFailureCopyWith<$Res>(_self.submitFailure!, (value) {
    return _then(_self.copyWith(submitFailure: value));
  });
}
}

// dart format on
