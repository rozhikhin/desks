// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'board_detail_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BoardDetailState {

 bool get isLoading; BoardDetail? get detail; bool get notFound; bool get boardDeleted; KanbanFailure? get loadFailure; KanbanFailure? get moveFailure;
/// Create a copy of BoardDetailState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardDetailStateCopyWith<BoardDetailState> get copyWith => _$BoardDetailStateCopyWithImpl<BoardDetailState>(this as BoardDetailState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BoardDetailState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailState&&(identical(other.isLoading, _this.isLoading) || other.isLoading == _this.isLoading)&&(identical(other.detail, _this.detail) || other.detail == _this.detail)&&(identical(other.notFound, _this.notFound) || other.notFound == _this.notFound)&&(identical(other.boardDeleted, _this.boardDeleted) || other.boardDeleted == _this.boardDeleted)&&(identical(other.loadFailure, _this.loadFailure) || other.loadFailure == _this.loadFailure)&&(identical(other.moveFailure, _this.moveFailure) || other.moveFailure == _this.moveFailure));
}


@override
int get hashCode {
  final _this = this as BoardDetailState;
  return Object.hash(runtimeType,_this.isLoading,_this.detail,_this.notFound,_this.boardDeleted,_this.loadFailure,_this.moveFailure);
}

@override
String toString() {
  final _this = this as BoardDetailState;
  return 'BoardDetailState(isLoading: ${_this.isLoading}, detail: ${_this.detail}, notFound: ${_this.notFound}, boardDeleted: ${_this.boardDeleted}, loadFailure: ${_this.loadFailure}, moveFailure: ${_this.moveFailure})';
}


}

/// @nodoc
abstract mixin class $BoardDetailStateCopyWith<$Res>  {
  factory $BoardDetailStateCopyWith(BoardDetailState value, $Res Function(BoardDetailState) _then) = _$BoardDetailStateCopyWithImpl;
@useResult
$Res call({
 bool isLoading, BoardDetail? detail, bool notFound, bool boardDeleted, KanbanFailure? loadFailure, KanbanFailure? moveFailure
});


$BoardDetailCopyWith<$Res>? get detail;$KanbanFailureCopyWith<$Res>? get loadFailure;$KanbanFailureCopyWith<$Res>? get moveFailure;

}
/// @nodoc
class _$BoardDetailStateCopyWithImpl<$Res>
    implements $BoardDetailStateCopyWith<$Res> {
  _$BoardDetailStateCopyWithImpl(this._self, this._then);

  final BoardDetailState _self;
  final $Res Function(BoardDetailState) _then;

/// Create a copy of BoardDetailState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isLoading = null,Object? detail = freezed,Object? notFound = null,Object? boardDeleted = null,Object? loadFailure = freezed,Object? moveFailure = freezed,}) {
  return _then(BoardDetailState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,detail: freezed == detail ? _self.detail : detail // ignore: cast_nullable_to_non_nullable
as BoardDetail?,notFound: null == notFound ? _self.notFound : notFound // ignore: cast_nullable_to_non_nullable
as bool,boardDeleted: null == boardDeleted ? _self.boardDeleted : boardDeleted // ignore: cast_nullable_to_non_nullable
as bool,loadFailure: freezed == loadFailure ? _self.loadFailure : loadFailure // ignore: cast_nullable_to_non_nullable
as KanbanFailure?,moveFailure: freezed == moveFailure ? _self.moveFailure : moveFailure // ignore: cast_nullable_to_non_nullable
as KanbanFailure?,
  ));
}
/// Create a copy of BoardDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BoardDetailCopyWith<$Res>? get detail {
    if (_self.detail == null) {
    return null;
  }

  return $BoardDetailCopyWith<$Res>(_self.detail!, (value) {
    return _then(_self.copyWith(detail: value));
  });
}/// Create a copy of BoardDetailState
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
}/// Create a copy of BoardDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$KanbanFailureCopyWith<$Res>? get moveFailure {
    if (_self.moveFailure == null) {
    return null;
  }

  return $KanbanFailureCopyWith<$Res>(_self.moveFailure!, (value) {
    return _then(_self.copyWith(moveFailure: value));
  });
}
}


/// Adds pattern-matching-related methods to [BoardDetailState].
extension BoardDetailStatePatterns on BoardDetailState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BoardDetailState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BoardDetailState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BoardDetailState value)  $default,){
final _that = this;
switch (_that) {
case _BoardDetailState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BoardDetailState value)?  $default,){
final _that = this;
switch (_that) {
case _BoardDetailState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool isLoading,  BoardDetail? detail,  bool notFound,  bool boardDeleted,  KanbanFailure? loadFailure,  KanbanFailure? moveFailure)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BoardDetailState() when $default != null:
return $default(_that.isLoading,_that.detail,_that.notFound,_that.boardDeleted,_that.loadFailure,_that.moveFailure);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool isLoading,  BoardDetail? detail,  bool notFound,  bool boardDeleted,  KanbanFailure? loadFailure,  KanbanFailure? moveFailure)  $default,) {final _that = this;
switch (_that) {
case _BoardDetailState():
return $default(_that.isLoading,_that.detail,_that.notFound,_that.boardDeleted,_that.loadFailure,_that.moveFailure);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool isLoading,  BoardDetail? detail,  bool notFound,  bool boardDeleted,  KanbanFailure? loadFailure,  KanbanFailure? moveFailure)?  $default,) {final _that = this;
switch (_that) {
case _BoardDetailState() when $default != null:
return $default(_that.isLoading,_that.detail,_that.notFound,_that.boardDeleted,_that.loadFailure,_that.moveFailure);case _:
  return null;

}
}

}

/// @nodoc


class _BoardDetailState implements BoardDetailState {
  const _BoardDetailState({this.isLoading = true, this.detail, this.notFound = false, this.boardDeleted = false, this.loadFailure, this.moveFailure});
  

@override@JsonKey() final  bool isLoading;
@override final  BoardDetail? detail;
@override@JsonKey() final  bool notFound;
@override@JsonKey() final  bool boardDeleted;
@override final  KanbanFailure? loadFailure;
@override final  KanbanFailure? moveFailure;

/// Create a copy of BoardDetailState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BoardDetailStateCopyWith<_BoardDetailState> get copyWith => __$BoardDetailStateCopyWithImpl<_BoardDetailState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BoardDetailState&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.detail, detail) || other.detail == detail)&&(identical(other.notFound, notFound) || other.notFound == notFound)&&(identical(other.boardDeleted, boardDeleted) || other.boardDeleted == boardDeleted)&&(identical(other.loadFailure, loadFailure) || other.loadFailure == loadFailure)&&(identical(other.moveFailure, moveFailure) || other.moveFailure == moveFailure));
}


@override
int get hashCode {
    return Object.hash(runtimeType,isLoading,detail,notFound,boardDeleted,loadFailure,moveFailure);
}

@override
String toString() {
    return 'BoardDetailState(isLoading: $isLoading, detail: $detail, notFound: $notFound, boardDeleted: $boardDeleted, loadFailure: $loadFailure, moveFailure: $moveFailure)';
}


}

/// @nodoc
abstract mixin class _$BoardDetailStateCopyWith<$Res> implements $BoardDetailStateCopyWith<$Res> {
  factory _$BoardDetailStateCopyWith(_BoardDetailState value, $Res Function(_BoardDetailState) _then) = __$BoardDetailStateCopyWithImpl;
@override @useResult
$Res call({
 bool isLoading, BoardDetail? detail, bool notFound, bool boardDeleted, KanbanFailure? loadFailure, KanbanFailure? moveFailure
});


@override $BoardDetailCopyWith<$Res>? get detail;@override $KanbanFailureCopyWith<$Res>? get loadFailure;@override $KanbanFailureCopyWith<$Res>? get moveFailure;

}
/// @nodoc
class __$BoardDetailStateCopyWithImpl<$Res>
    implements _$BoardDetailStateCopyWith<$Res> {
  __$BoardDetailStateCopyWithImpl(this._self, this._then);

  final _BoardDetailState _self;
  final $Res Function(_BoardDetailState) _then;

/// Create a copy of BoardDetailState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isLoading = null,Object? detail = freezed,Object? notFound = null,Object? boardDeleted = null,Object? loadFailure = freezed,Object? moveFailure = freezed,}) {
  return _then(_BoardDetailState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,detail: freezed == detail ? _self.detail : detail // ignore: cast_nullable_to_non_nullable
as BoardDetail?,notFound: null == notFound ? _self.notFound : notFound // ignore: cast_nullable_to_non_nullable
as bool,boardDeleted: null == boardDeleted ? _self.boardDeleted : boardDeleted // ignore: cast_nullable_to_non_nullable
as bool,loadFailure: freezed == loadFailure ? _self.loadFailure : loadFailure // ignore: cast_nullable_to_non_nullable
as KanbanFailure?,moveFailure: freezed == moveFailure ? _self.moveFailure : moveFailure // ignore: cast_nullable_to_non_nullable
as KanbanFailure?,
  ));
}

/// Create a copy of BoardDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BoardDetailCopyWith<$Res>? get detail {
    if (_self.detail == null) {
    return null;
  }

  return $BoardDetailCopyWith<$Res>(_self.detail!, (value) {
    return _then(_self.copyWith(detail: value));
  });
}/// Create a copy of BoardDetailState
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
}/// Create a copy of BoardDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$KanbanFailureCopyWith<$Res>? get moveFailure {
    if (_self.moveFailure == null) {
    return null;
  }

  return $KanbanFailureCopyWith<$Res>(_self.moveFailure!, (value) {
    return _then(_self.copyWith(moveFailure: value));
  });
}
}

// dart format on
