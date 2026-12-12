// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'board_detail_event.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BoardOrderAction {

 int get targetIndex;
/// Create a copy of BoardOrderAction
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardOrderActionCopyWith<BoardOrderAction> get copyWith => _$BoardOrderActionCopyWithImpl<BoardOrderAction>(this as BoardOrderAction, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BoardOrderAction;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardOrderAction&&(identical(other.targetIndex, _this.targetIndex) || other.targetIndex == _this.targetIndex));
}


@override
int get hashCode {
  final _this = this as BoardOrderAction;
  return Object.hash(runtimeType,_this.targetIndex);
}

@override
String toString() {
  final _this = this as BoardOrderAction;
  return 'BoardOrderAction(targetIndex: ${_this.targetIndex})';
}


}

/// @nodoc
abstract mixin class $BoardOrderActionCopyWith<$Res>  {
  factory $BoardOrderActionCopyWith(BoardOrderAction value, $Res Function(BoardOrderAction) _then) = _$BoardOrderActionCopyWithImpl;
@useResult
$Res call({
 int targetIndex
});




}
/// @nodoc
class _$BoardOrderActionCopyWithImpl<$Res>
    implements $BoardOrderActionCopyWith<$Res> {
  _$BoardOrderActionCopyWithImpl(this._self, this._then);

  final BoardOrderAction _self;
  final $Res Function(BoardOrderAction) _then;

/// Create a copy of BoardOrderAction
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? targetIndex = null,}) {
  return _then(_self.copyWith(
targetIndex: null == targetIndex ? _self.targetIndex : targetIndex // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [BoardOrderAction].
extension BoardOrderActionPatterns on BoardOrderAction {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( BoardReorderLists value)?  reorderLists,TResult Function( BoardMoveCard value)?  moveCard,required TResult orElse(),}){
final _that = this;
switch (_that) {
case BoardReorderLists() when reorderLists != null:
return reorderLists(_that);case BoardMoveCard() when moveCard != null:
return moveCard(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( BoardReorderLists value)  reorderLists,required TResult Function( BoardMoveCard value)  moveCard,}){
final _that = this;
switch (_that) {
case BoardReorderLists():
return reorderLists(_that);case BoardMoveCard():
return moveCard(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( BoardReorderLists value)?  reorderLists,TResult? Function( BoardMoveCard value)?  moveCard,}){
final _that = this;
switch (_that) {
case BoardReorderLists() when reorderLists != null:
return reorderLists(_that);case BoardMoveCard() when moveCard != null:
return moveCard(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( UniqueId listId,  int targetIndex)?  reorderLists,TResult Function( UniqueId cardId,  UniqueId targetListId,  int targetIndex)?  moveCard,required TResult orElse(),}) {final _that = this;
switch (_that) {
case BoardReorderLists() when reorderLists != null:
return reorderLists(_that.listId,_that.targetIndex);case BoardMoveCard() when moveCard != null:
return moveCard(_that.cardId,_that.targetListId,_that.targetIndex);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( UniqueId listId,  int targetIndex)  reorderLists,required TResult Function( UniqueId cardId,  UniqueId targetListId,  int targetIndex)  moveCard,}) {final _that = this;
switch (_that) {
case BoardReorderLists():
return reorderLists(_that.listId,_that.targetIndex);case BoardMoveCard():
return moveCard(_that.cardId,_that.targetListId,_that.targetIndex);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( UniqueId listId,  int targetIndex)?  reorderLists,TResult? Function( UniqueId cardId,  UniqueId targetListId,  int targetIndex)?  moveCard,}) {final _that = this;
switch (_that) {
case BoardReorderLists() when reorderLists != null:
return reorderLists(_that.listId,_that.targetIndex);case BoardMoveCard() when moveCard != null:
return moveCard(_that.cardId,_that.targetListId,_that.targetIndex);case _:
  return null;

}
}

}

/// @nodoc


class BoardReorderLists implements BoardOrderAction {
  const BoardReorderLists({required this.listId, required this.targetIndex});
  

 final  UniqueId listId;
@override final  int targetIndex;

/// Create a copy of BoardOrderAction
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardReorderListsCopyWith<BoardReorderLists> get copyWith => _$BoardReorderListsCopyWithImpl<BoardReorderLists>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardReorderLists&&(identical(other.listId, listId) || other.listId == listId)&&(identical(other.targetIndex, targetIndex) || other.targetIndex == targetIndex));
}


@override
int get hashCode {
    return Object.hash(runtimeType,listId,targetIndex);
}

@override
String toString() {
    return 'BoardOrderAction.reorderLists(listId: $listId, targetIndex: $targetIndex)';
}


}

/// @nodoc
abstract mixin class $BoardReorderListsCopyWith<$Res> implements $BoardOrderActionCopyWith<$Res> {
  factory $BoardReorderListsCopyWith(BoardReorderLists value, $Res Function(BoardReorderLists) _then) = _$BoardReorderListsCopyWithImpl;
@override @useResult
$Res call({
 UniqueId listId, int targetIndex
});




}
/// @nodoc
class _$BoardReorderListsCopyWithImpl<$Res>
    implements $BoardReorderListsCopyWith<$Res> {
  _$BoardReorderListsCopyWithImpl(this._self, this._then);

  final BoardReorderLists _self;
  final $Res Function(BoardReorderLists) _then;

/// Create a copy of BoardOrderAction
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? listId = null,Object? targetIndex = null,}) {
  return _then(BoardReorderLists(
listId: null == listId ? _self.listId : listId // ignore: cast_nullable_to_non_nullable
as UniqueId,targetIndex: null == targetIndex ? _self.targetIndex : targetIndex // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc


class BoardMoveCard implements BoardOrderAction {
  const BoardMoveCard({required this.cardId, required this.targetListId, required this.targetIndex});
  

 final  UniqueId cardId;
 final  UniqueId targetListId;
@override final  int targetIndex;

/// Create a copy of BoardOrderAction
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardMoveCardCopyWith<BoardMoveCard> get copyWith => _$BoardMoveCardCopyWithImpl<BoardMoveCard>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardMoveCard&&(identical(other.cardId, cardId) || other.cardId == cardId)&&(identical(other.targetListId, targetListId) || other.targetListId == targetListId)&&(identical(other.targetIndex, targetIndex) || other.targetIndex == targetIndex));
}


@override
int get hashCode {
    return Object.hash(runtimeType,cardId,targetListId,targetIndex);
}

@override
String toString() {
    return 'BoardOrderAction.moveCard(cardId: $cardId, targetListId: $targetListId, targetIndex: $targetIndex)';
}


}

/// @nodoc
abstract mixin class $BoardMoveCardCopyWith<$Res> implements $BoardOrderActionCopyWith<$Res> {
  factory $BoardMoveCardCopyWith(BoardMoveCard value, $Res Function(BoardMoveCard) _then) = _$BoardMoveCardCopyWithImpl;
@override @useResult
$Res call({
 UniqueId cardId, UniqueId targetListId, int targetIndex
});




}
/// @nodoc
class _$BoardMoveCardCopyWithImpl<$Res>
    implements $BoardMoveCardCopyWith<$Res> {
  _$BoardMoveCardCopyWithImpl(this._self, this._then);

  final BoardMoveCard _self;
  final $Res Function(BoardMoveCard) _then;

/// Create a copy of BoardOrderAction
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? cardId = null,Object? targetListId = null,Object? targetIndex = null,}) {
  return _then(BoardMoveCard(
cardId: null == cardId ? _self.cardId : cardId // ignore: cast_nullable_to_non_nullable
as UniqueId,targetListId: null == targetListId ? _self.targetListId : targetListId // ignore: cast_nullable_to_non_nullable
as UniqueId,targetIndex: null == targetIndex ? _self.targetIndex : targetIndex // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$BoardDetailEvent {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailEvent);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BoardDetailEvent()';
}


}

/// @nodoc
class $BoardDetailEventCopyWith<$Res>  {
$BoardDetailEventCopyWith(BoardDetailEvent _, $Res Function(BoardDetailEvent) __);
}


/// Adds pattern-matching-related methods to [BoardDetailEvent].
extension BoardDetailEventPatterns on BoardDetailEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( BoardDetailStarted value)?  started,TResult Function( BoardDetailOrderActionRequested value)?  orderActionRequested,TResult Function( BoardDetailMoveFailureCleared value)?  moveFailureCleared,TResult Function( BoardDetailBoardDeletedMarked value)?  boardDeletedMarked,required TResult orElse(),}){
final _that = this;
switch (_that) {
case BoardDetailStarted() when started != null:
return started(_that);case BoardDetailOrderActionRequested() when orderActionRequested != null:
return orderActionRequested(_that);case BoardDetailMoveFailureCleared() when moveFailureCleared != null:
return moveFailureCleared(_that);case BoardDetailBoardDeletedMarked() when boardDeletedMarked != null:
return boardDeletedMarked(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( BoardDetailStarted value)  started,required TResult Function( BoardDetailOrderActionRequested value)  orderActionRequested,required TResult Function( BoardDetailMoveFailureCleared value)  moveFailureCleared,required TResult Function( BoardDetailBoardDeletedMarked value)  boardDeletedMarked,}){
final _that = this;
switch (_that) {
case BoardDetailStarted():
return started(_that);case BoardDetailOrderActionRequested():
return orderActionRequested(_that);case BoardDetailMoveFailureCleared():
return moveFailureCleared(_that);case BoardDetailBoardDeletedMarked():
return boardDeletedMarked(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( BoardDetailStarted value)?  started,TResult? Function( BoardDetailOrderActionRequested value)?  orderActionRequested,TResult? Function( BoardDetailMoveFailureCleared value)?  moveFailureCleared,TResult? Function( BoardDetailBoardDeletedMarked value)?  boardDeletedMarked,}){
final _that = this;
switch (_that) {
case BoardDetailStarted() when started != null:
return started(_that);case BoardDetailOrderActionRequested() when orderActionRequested != null:
return orderActionRequested(_that);case BoardDetailMoveFailureCleared() when moveFailureCleared != null:
return moveFailureCleared(_that);case BoardDetailBoardDeletedMarked() when boardDeletedMarked != null:
return boardDeletedMarked(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( UniqueId ownerId,  UniqueId boardId)?  started,TResult Function( BoardOrderAction action)?  orderActionRequested,TResult Function()?  moveFailureCleared,TResult Function()?  boardDeletedMarked,required TResult orElse(),}) {final _that = this;
switch (_that) {
case BoardDetailStarted() when started != null:
return started(_that.ownerId,_that.boardId);case BoardDetailOrderActionRequested() when orderActionRequested != null:
return orderActionRequested(_that.action);case BoardDetailMoveFailureCleared() when moveFailureCleared != null:
return moveFailureCleared();case BoardDetailBoardDeletedMarked() when boardDeletedMarked != null:
return boardDeletedMarked();case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( UniqueId ownerId,  UniqueId boardId)  started,required TResult Function( BoardOrderAction action)  orderActionRequested,required TResult Function()  moveFailureCleared,required TResult Function()  boardDeletedMarked,}) {final _that = this;
switch (_that) {
case BoardDetailStarted():
return started(_that.ownerId,_that.boardId);case BoardDetailOrderActionRequested():
return orderActionRequested(_that.action);case BoardDetailMoveFailureCleared():
return moveFailureCleared();case BoardDetailBoardDeletedMarked():
return boardDeletedMarked();}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( UniqueId ownerId,  UniqueId boardId)?  started,TResult? Function( BoardOrderAction action)?  orderActionRequested,TResult? Function()?  moveFailureCleared,TResult? Function()?  boardDeletedMarked,}) {final _that = this;
switch (_that) {
case BoardDetailStarted() when started != null:
return started(_that.ownerId,_that.boardId);case BoardDetailOrderActionRequested() when orderActionRequested != null:
return orderActionRequested(_that.action);case BoardDetailMoveFailureCleared() when moveFailureCleared != null:
return moveFailureCleared();case BoardDetailBoardDeletedMarked() when boardDeletedMarked != null:
return boardDeletedMarked();case _:
  return null;

}
}

}

/// @nodoc


class BoardDetailStarted implements BoardDetailEvent {
  const BoardDetailStarted({required this.ownerId, required this.boardId});
  

 final  UniqueId ownerId;
 final  UniqueId boardId;

/// Create a copy of BoardDetailEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardDetailStartedCopyWith<BoardDetailStarted> get copyWith => _$BoardDetailStartedCopyWithImpl<BoardDetailStarted>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailStarted&&(identical(other.ownerId, ownerId) || other.ownerId == ownerId)&&(identical(other.boardId, boardId) || other.boardId == boardId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,ownerId,boardId);
}

@override
String toString() {
    return 'BoardDetailEvent.started(ownerId: $ownerId, boardId: $boardId)';
}


}

/// @nodoc
abstract mixin class $BoardDetailStartedCopyWith<$Res> implements $BoardDetailEventCopyWith<$Res> {
  factory $BoardDetailStartedCopyWith(BoardDetailStarted value, $Res Function(BoardDetailStarted) _then) = _$BoardDetailStartedCopyWithImpl;
@useResult
$Res call({
 UniqueId ownerId, UniqueId boardId
});




}
/// @nodoc
class _$BoardDetailStartedCopyWithImpl<$Res>
    implements $BoardDetailStartedCopyWith<$Res> {
  _$BoardDetailStartedCopyWithImpl(this._self, this._then);

  final BoardDetailStarted _self;
  final $Res Function(BoardDetailStarted) _then;

/// Create a copy of BoardDetailEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? ownerId = null,Object? boardId = null,}) {
  return _then(BoardDetailStarted(
ownerId: null == ownerId ? _self.ownerId : ownerId // ignore: cast_nullable_to_non_nullable
as UniqueId,boardId: null == boardId ? _self.boardId : boardId // ignore: cast_nullable_to_non_nullable
as UniqueId,
  ));
}


}

/// @nodoc


class BoardDetailOrderActionRequested implements BoardDetailEvent {
  const BoardDetailOrderActionRequested(this.action);
  

 final  BoardOrderAction action;

/// Create a copy of BoardDetailEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardDetailOrderActionRequestedCopyWith<BoardDetailOrderActionRequested> get copyWith => _$BoardDetailOrderActionRequestedCopyWithImpl<BoardDetailOrderActionRequested>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailOrderActionRequested&&(identical(other.action, action) || other.action == action));
}


@override
int get hashCode {
    return Object.hash(runtimeType,action);
}

@override
String toString() {
    return 'BoardDetailEvent.orderActionRequested(action: $action)';
}


}

/// @nodoc
abstract mixin class $BoardDetailOrderActionRequestedCopyWith<$Res> implements $BoardDetailEventCopyWith<$Res> {
  factory $BoardDetailOrderActionRequestedCopyWith(BoardDetailOrderActionRequested value, $Res Function(BoardDetailOrderActionRequested) _then) = _$BoardDetailOrderActionRequestedCopyWithImpl;
@useResult
$Res call({
 BoardOrderAction action
});


$BoardOrderActionCopyWith<$Res> get action;

}
/// @nodoc
class _$BoardDetailOrderActionRequestedCopyWithImpl<$Res>
    implements $BoardDetailOrderActionRequestedCopyWith<$Res> {
  _$BoardDetailOrderActionRequestedCopyWithImpl(this._self, this._then);

  final BoardDetailOrderActionRequested _self;
  final $Res Function(BoardDetailOrderActionRequested) _then;

/// Create a copy of BoardDetailEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? action = null,}) {
  return _then(BoardDetailOrderActionRequested(
null == action ? _self.action : action // ignore: cast_nullable_to_non_nullable
as BoardOrderAction,
  ));
}

/// Create a copy of BoardDetailEvent
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BoardOrderActionCopyWith<$Res> get action {
  
  return $BoardOrderActionCopyWith<$Res>(_self.action, (value) {
    return _then(_self.copyWith(action: value));
  });
}
}

/// @nodoc


class BoardDetailMoveFailureCleared implements BoardDetailEvent {
  const BoardDetailMoveFailureCleared();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailMoveFailureCleared);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BoardDetailEvent.moveFailureCleared()';
}


}




/// @nodoc


class BoardDetailBoardDeletedMarked implements BoardDetailEvent {
  const BoardDetailBoardDeletedMarked();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailBoardDeletedMarked);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BoardDetailEvent.boardDeletedMarked()';
}


}




// dart format on
