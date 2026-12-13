// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'boards_event.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BoardsEvent {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardsEvent);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BoardsEvent()';
}


}

/// @nodoc
class $BoardsEventCopyWith<$Res>  {
$BoardsEventCopyWith(BoardsEvent _, $Res Function(BoardsEvent) __);
}


/// Adds pattern-matching-related methods to [BoardsEvent].
extension BoardsEventPatterns on BoardsEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( BoardsStarted value)?  started,TResult Function( BoardsReorderRequested value)?  reorderRequested,TResult Function( BoardsReorderFailureCleared value)?  reorderFailureCleared,required TResult orElse(),}){
final _that = this;
switch (_that) {
case BoardsStarted() when started != null:
return started(_that);case BoardsReorderRequested() when reorderRequested != null:
return reorderRequested(_that);case BoardsReorderFailureCleared() when reorderFailureCleared != null:
return reorderFailureCleared(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( BoardsStarted value)  started,required TResult Function( BoardsReorderRequested value)  reorderRequested,required TResult Function( BoardsReorderFailureCleared value)  reorderFailureCleared,}){
final _that = this;
switch (_that) {
case BoardsStarted():
return started(_that);case BoardsReorderRequested():
return reorderRequested(_that);case BoardsReorderFailureCleared():
return reorderFailureCleared(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( BoardsStarted value)?  started,TResult? Function( BoardsReorderRequested value)?  reorderRequested,TResult? Function( BoardsReorderFailureCleared value)?  reorderFailureCleared,}){
final _that = this;
switch (_that) {
case BoardsStarted() when started != null:
return started(_that);case BoardsReorderRequested() when reorderRequested != null:
return reorderRequested(_that);case BoardsReorderFailureCleared() when reorderFailureCleared != null:
return reorderFailureCleared(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( UniqueId ownerId)?  started,TResult Function( UniqueId boardId,  int targetIndex)?  reorderRequested,TResult Function()?  reorderFailureCleared,required TResult orElse(),}) {final _that = this;
switch (_that) {
case BoardsStarted() when started != null:
return started(_that.ownerId);case BoardsReorderRequested() when reorderRequested != null:
return reorderRequested(_that.boardId,_that.targetIndex);case BoardsReorderFailureCleared() when reorderFailureCleared != null:
return reorderFailureCleared();case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( UniqueId ownerId)  started,required TResult Function( UniqueId boardId,  int targetIndex)  reorderRequested,required TResult Function()  reorderFailureCleared,}) {final _that = this;
switch (_that) {
case BoardsStarted():
return started(_that.ownerId);case BoardsReorderRequested():
return reorderRequested(_that.boardId,_that.targetIndex);case BoardsReorderFailureCleared():
return reorderFailureCleared();}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( UniqueId ownerId)?  started,TResult? Function( UniqueId boardId,  int targetIndex)?  reorderRequested,TResult? Function()?  reorderFailureCleared,}) {final _that = this;
switch (_that) {
case BoardsStarted() when started != null:
return started(_that.ownerId);case BoardsReorderRequested() when reorderRequested != null:
return reorderRequested(_that.boardId,_that.targetIndex);case BoardsReorderFailureCleared() when reorderFailureCleared != null:
return reorderFailureCleared();case _:
  return null;

}
}

}

/// @nodoc


class BoardsStarted implements BoardsEvent {
  const BoardsStarted(this.ownerId);
  

 final  UniqueId ownerId;

/// Create a copy of BoardsEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardsStartedCopyWith<BoardsStarted> get copyWith => _$BoardsStartedCopyWithImpl<BoardsStarted>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardsStarted&&(identical(other.ownerId, ownerId) || other.ownerId == ownerId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,ownerId);
}

@override
String toString() {
    return 'BoardsEvent.started(ownerId: $ownerId)';
}


}

/// @nodoc
abstract mixin class $BoardsStartedCopyWith<$Res> implements $BoardsEventCopyWith<$Res> {
  factory $BoardsStartedCopyWith(BoardsStarted value, $Res Function(BoardsStarted) _then) = _$BoardsStartedCopyWithImpl;
@useResult
$Res call({
 UniqueId ownerId
});




}
/// @nodoc
class _$BoardsStartedCopyWithImpl<$Res>
    implements $BoardsStartedCopyWith<$Res> {
  _$BoardsStartedCopyWithImpl(this._self, this._then);

  final BoardsStarted _self;
  final $Res Function(BoardsStarted) _then;

/// Create a copy of BoardsEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? ownerId = null,}) {
  return _then(BoardsStarted(
null == ownerId ? _self.ownerId : ownerId // ignore: cast_nullable_to_non_nullable
as UniqueId,
  ));
}


}

/// @nodoc


class BoardsReorderRequested implements BoardsEvent {
  const BoardsReorderRequested({required this.boardId, required this.targetIndex});
  

 final  UniqueId boardId;
 final  int targetIndex;

/// Create a copy of BoardsEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardsReorderRequestedCopyWith<BoardsReorderRequested> get copyWith => _$BoardsReorderRequestedCopyWithImpl<BoardsReorderRequested>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardsReorderRequested&&(identical(other.boardId, boardId) || other.boardId == boardId)&&(identical(other.targetIndex, targetIndex) || other.targetIndex == targetIndex));
}


@override
int get hashCode {
    return Object.hash(runtimeType,boardId,targetIndex);
}

@override
String toString() {
    return 'BoardsEvent.reorderRequested(boardId: $boardId, targetIndex: $targetIndex)';
}


}

/// @nodoc
abstract mixin class $BoardsReorderRequestedCopyWith<$Res> implements $BoardsEventCopyWith<$Res> {
  factory $BoardsReorderRequestedCopyWith(BoardsReorderRequested value, $Res Function(BoardsReorderRequested) _then) = _$BoardsReorderRequestedCopyWithImpl;
@useResult
$Res call({
 UniqueId boardId, int targetIndex
});




}
/// @nodoc
class _$BoardsReorderRequestedCopyWithImpl<$Res>
    implements $BoardsReorderRequestedCopyWith<$Res> {
  _$BoardsReorderRequestedCopyWithImpl(this._self, this._then);

  final BoardsReorderRequested _self;
  final $Res Function(BoardsReorderRequested) _then;

/// Create a copy of BoardsEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? boardId = null,Object? targetIndex = null,}) {
  return _then(BoardsReorderRequested(
boardId: null == boardId ? _self.boardId : boardId // ignore: cast_nullable_to_non_nullable
as UniqueId,targetIndex: null == targetIndex ? _self.targetIndex : targetIndex // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc


class BoardsReorderFailureCleared implements BoardsEvent {
  const BoardsReorderFailureCleared();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardsReorderFailureCleared);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BoardsEvent.reorderFailureCleared()';
}


}




// dart format on
