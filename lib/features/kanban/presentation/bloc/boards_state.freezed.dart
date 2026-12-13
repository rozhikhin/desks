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

 bool get isLoading; List<Board> get boards; bool get showTodayBoard; KanbanFailure? get loadFailure; KanbanFailure? get reorderFailure; SettingsFailure? get preferencesFailure;
/// Create a copy of BoardsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardsStateCopyWith<BoardsState> get copyWith => _$BoardsStateCopyWithImpl<BoardsState>(this as BoardsState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BoardsState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardsState&&(identical(other.isLoading, _this.isLoading) || other.isLoading == _this.isLoading)&&const DeepCollectionEquality().equals(other.boards, _this.boards)&&(identical(other.showTodayBoard, _this.showTodayBoard) || other.showTodayBoard == _this.showTodayBoard)&&(identical(other.loadFailure, _this.loadFailure) || other.loadFailure == _this.loadFailure)&&(identical(other.reorderFailure, _this.reorderFailure) || other.reorderFailure == _this.reorderFailure)&&(identical(other.preferencesFailure, _this.preferencesFailure) || other.preferencesFailure == _this.preferencesFailure));
}


@override
int get hashCode {
  final _this = this as BoardsState;
  return Object.hash(runtimeType,_this.isLoading,const DeepCollectionEquality().hash(_this.boards),_this.showTodayBoard,_this.loadFailure,_this.reorderFailure,_this.preferencesFailure);
}

@override
String toString() {
  final _this = this as BoardsState;
  return 'BoardsState(isLoading: ${_this.isLoading}, boards: ${_this.boards}, showTodayBoard: ${_this.showTodayBoard}, loadFailure: ${_this.loadFailure}, reorderFailure: ${_this.reorderFailure}, preferencesFailure: ${_this.preferencesFailure})';
}


}

/// @nodoc
abstract mixin class $BoardsStateCopyWith<$Res>  {
  factory $BoardsStateCopyWith(BoardsState value, $Res Function(BoardsState) _then) = _$BoardsStateCopyWithImpl;
@useResult
$Res call({
 bool isLoading, List<Board> boards, bool showTodayBoard, KanbanFailure? loadFailure, KanbanFailure? reorderFailure, SettingsFailure? preferencesFailure
});


$KanbanFailureCopyWith<$Res>? get loadFailure;$KanbanFailureCopyWith<$Res>? get reorderFailure;$SettingsFailureCopyWith<$Res>? get preferencesFailure;

}
/// @nodoc
class _$BoardsStateCopyWithImpl<$Res>
    implements $BoardsStateCopyWith<$Res> {
  _$BoardsStateCopyWithImpl(this._self, this._then);

  final BoardsState _self;
  final $Res Function(BoardsState) _then;

/// Create a copy of BoardsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isLoading = null,Object? boards = null,Object? showTodayBoard = null,Object? loadFailure = freezed,Object? reorderFailure = freezed,Object? preferencesFailure = freezed,}) {
  return _then(BoardsState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,boards: null == boards ? _self.boards : boards // ignore: cast_nullable_to_non_nullable
as List<Board>,showTodayBoard: null == showTodayBoard ? _self.showTodayBoard : showTodayBoard // ignore: cast_nullable_to_non_nullable
as bool,loadFailure: freezed == loadFailure ? _self.loadFailure : loadFailure // ignore: cast_nullable_to_non_nullable
as KanbanFailure?,reorderFailure: freezed == reorderFailure ? _self.reorderFailure : reorderFailure // ignore: cast_nullable_to_non_nullable
as KanbanFailure?,preferencesFailure: freezed == preferencesFailure ? _self.preferencesFailure : preferencesFailure // ignore: cast_nullable_to_non_nullable
as SettingsFailure?,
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
$KanbanFailureCopyWith<$Res>? get reorderFailure {
    if (_self.reorderFailure == null) {
    return null;
  }

  return $KanbanFailureCopyWith<$Res>(_self.reorderFailure!, (value) {
    return _then(_self.copyWith(reorderFailure: value));
  });
}/// Create a copy of BoardsState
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool isLoading,  List<Board> boards,  bool showTodayBoard,  KanbanFailure? loadFailure,  KanbanFailure? reorderFailure,  SettingsFailure? preferencesFailure)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BoardsState() when $default != null:
return $default(_that.isLoading,_that.boards,_that.showTodayBoard,_that.loadFailure,_that.reorderFailure,_that.preferencesFailure);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool isLoading,  List<Board> boards,  bool showTodayBoard,  KanbanFailure? loadFailure,  KanbanFailure? reorderFailure,  SettingsFailure? preferencesFailure)  $default,) {final _that = this;
switch (_that) {
case _BoardsState():
return $default(_that.isLoading,_that.boards,_that.showTodayBoard,_that.loadFailure,_that.reorderFailure,_that.preferencesFailure);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool isLoading,  List<Board> boards,  bool showTodayBoard,  KanbanFailure? loadFailure,  KanbanFailure? reorderFailure,  SettingsFailure? preferencesFailure)?  $default,) {final _that = this;
switch (_that) {
case _BoardsState() when $default != null:
return $default(_that.isLoading,_that.boards,_that.showTodayBoard,_that.loadFailure,_that.reorderFailure,_that.preferencesFailure);case _:
  return null;

}
}

}

/// @nodoc


class _BoardsState implements BoardsState {
  const _BoardsState({this.isLoading = true,  List<Board> boards = const <Board>[], this.showTodayBoard = false, this.loadFailure, this.reorderFailure, this.preferencesFailure}): _boards = boards;
  

@override@JsonKey() final  bool isLoading;
 final  List<Board> _boards;
@override@JsonKey() List<Board> get boards {
  if (_boards is EqualUnmodifiableListView) return _boards;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_boards);
}

@override@JsonKey() final  bool showTodayBoard;
@override final  KanbanFailure? loadFailure;
@override final  KanbanFailure? reorderFailure;
@override final  SettingsFailure? preferencesFailure;

/// Create a copy of BoardsState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BoardsStateCopyWith<_BoardsState> get copyWith => __$BoardsStateCopyWithImpl<_BoardsState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BoardsState&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&const DeepCollectionEquality().equals(other.boards, _boards)&&(identical(other.showTodayBoard, showTodayBoard) || other.showTodayBoard == showTodayBoard)&&(identical(other.loadFailure, loadFailure) || other.loadFailure == loadFailure)&&(identical(other.reorderFailure, reorderFailure) || other.reorderFailure == reorderFailure)&&(identical(other.preferencesFailure, preferencesFailure) || other.preferencesFailure == preferencesFailure));
}


@override
int get hashCode {
    return Object.hash(runtimeType,isLoading,const DeepCollectionEquality().hash(_boards),showTodayBoard,loadFailure,reorderFailure,preferencesFailure);
}

@override
String toString() {
    return 'BoardsState(isLoading: $isLoading, boards: $boards, showTodayBoard: $showTodayBoard, loadFailure: $loadFailure, reorderFailure: $reorderFailure, preferencesFailure: $preferencesFailure)';
}


}

/// @nodoc
abstract mixin class _$BoardsStateCopyWith<$Res> implements $BoardsStateCopyWith<$Res> {
  factory _$BoardsStateCopyWith(_BoardsState value, $Res Function(_BoardsState) _then) = __$BoardsStateCopyWithImpl;
@override @useResult
$Res call({
 bool isLoading, List<Board> boards, bool showTodayBoard, KanbanFailure? loadFailure, KanbanFailure? reorderFailure, SettingsFailure? preferencesFailure
});


@override $KanbanFailureCopyWith<$Res>? get loadFailure;@override $KanbanFailureCopyWith<$Res>? get reorderFailure;@override $SettingsFailureCopyWith<$Res>? get preferencesFailure;

}
/// @nodoc
class __$BoardsStateCopyWithImpl<$Res>
    implements _$BoardsStateCopyWith<$Res> {
  __$BoardsStateCopyWithImpl(this._self, this._then);

  final _BoardsState _self;
  final $Res Function(_BoardsState) _then;

/// Create a copy of BoardsState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isLoading = null,Object? boards = null,Object? showTodayBoard = null,Object? loadFailure = freezed,Object? reorderFailure = freezed,Object? preferencesFailure = freezed,}) {
  return _then(_BoardsState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,boards: null == boards ? _self._boards : boards // ignore: cast_nullable_to_non_nullable
as List<Board>,showTodayBoard: null == showTodayBoard ? _self.showTodayBoard : showTodayBoard // ignore: cast_nullable_to_non_nullable
as bool,loadFailure: freezed == loadFailure ? _self.loadFailure : loadFailure // ignore: cast_nullable_to_non_nullable
as KanbanFailure?,reorderFailure: freezed == reorderFailure ? _self.reorderFailure : reorderFailure // ignore: cast_nullable_to_non_nullable
as KanbanFailure?,preferencesFailure: freezed == preferencesFailure ? _self.preferencesFailure : preferencesFailure // ignore: cast_nullable_to_non_nullable
as SettingsFailure?,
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
$KanbanFailureCopyWith<$Res>? get reorderFailure {
    if (_self.reorderFailure == null) {
    return null;
  }

  return $KanbanFailureCopyWith<$Res>(_self.reorderFailure!, (value) {
    return _then(_self.copyWith(reorderFailure: value));
  });
}/// Create a copy of BoardsState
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
