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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( BoardDetailStarted value)?  started,TResult Function( BoardDetailCreateListRequested value)?  createListRequested,TResult Function( BoardDetailCreateCardRequested value)?  createCardRequested,TResult Function( BoardDetailListFailureCleared value)?  listFailureCleared,TResult Function( BoardDetailCardFailureCleared value)?  cardFailureCleared,TResult Function( BoardDetailRenameBoardRequested value)?  renameBoardRequested,TResult Function( BoardDetailBoardRenameFailureCleared value)?  boardRenameFailureCleared,TResult Function( BoardDetailDeleteBoardRequested value)?  deleteBoardRequested,TResult Function( BoardDetailBoardDeleteFailureCleared value)?  boardDeleteFailureCleared,TResult Function( BoardDetailRenameListRequested value)?  renameListRequested,TResult Function( BoardDetailListRenameFailureCleared value)?  listRenameFailureCleared,TResult Function( BoardDetailDeleteListRequested value)?  deleteListRequested,TResult Function( BoardDetailListDeleteFailureCleared value)?  listDeleteFailureCleared,TResult Function( BoardDetailUpdateCardRequested value)?  updateCardRequested,TResult Function( BoardDetailCardUpdateFailureCleared value)?  cardUpdateFailureCleared,TResult Function( BoardDetailDeleteCardRequested value)?  deleteCardRequested,TResult Function( BoardDetailCardDeleteFailureCleared value)?  cardDeleteFailureCleared,TResult Function( BoardDetailOrderActionRequested value)?  orderActionRequested,required TResult orElse(),}){
final _that = this;
switch (_that) {
case BoardDetailStarted() when started != null:
return started(_that);case BoardDetailCreateListRequested() when createListRequested != null:
return createListRequested(_that);case BoardDetailCreateCardRequested() when createCardRequested != null:
return createCardRequested(_that);case BoardDetailListFailureCleared() when listFailureCleared != null:
return listFailureCleared(_that);case BoardDetailCardFailureCleared() when cardFailureCleared != null:
return cardFailureCleared(_that);case BoardDetailRenameBoardRequested() when renameBoardRequested != null:
return renameBoardRequested(_that);case BoardDetailBoardRenameFailureCleared() when boardRenameFailureCleared != null:
return boardRenameFailureCleared(_that);case BoardDetailDeleteBoardRequested() when deleteBoardRequested != null:
return deleteBoardRequested(_that);case BoardDetailBoardDeleteFailureCleared() when boardDeleteFailureCleared != null:
return boardDeleteFailureCleared(_that);case BoardDetailRenameListRequested() when renameListRequested != null:
return renameListRequested(_that);case BoardDetailListRenameFailureCleared() when listRenameFailureCleared != null:
return listRenameFailureCleared(_that);case BoardDetailDeleteListRequested() when deleteListRequested != null:
return deleteListRequested(_that);case BoardDetailListDeleteFailureCleared() when listDeleteFailureCleared != null:
return listDeleteFailureCleared(_that);case BoardDetailUpdateCardRequested() when updateCardRequested != null:
return updateCardRequested(_that);case BoardDetailCardUpdateFailureCleared() when cardUpdateFailureCleared != null:
return cardUpdateFailureCleared(_that);case BoardDetailDeleteCardRequested() when deleteCardRequested != null:
return deleteCardRequested(_that);case BoardDetailCardDeleteFailureCleared() when cardDeleteFailureCleared != null:
return cardDeleteFailureCleared(_that);case BoardDetailOrderActionRequested() when orderActionRequested != null:
return orderActionRequested(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( BoardDetailStarted value)  started,required TResult Function( BoardDetailCreateListRequested value)  createListRequested,required TResult Function( BoardDetailCreateCardRequested value)  createCardRequested,required TResult Function( BoardDetailListFailureCleared value)  listFailureCleared,required TResult Function( BoardDetailCardFailureCleared value)  cardFailureCleared,required TResult Function( BoardDetailRenameBoardRequested value)  renameBoardRequested,required TResult Function( BoardDetailBoardRenameFailureCleared value)  boardRenameFailureCleared,required TResult Function( BoardDetailDeleteBoardRequested value)  deleteBoardRequested,required TResult Function( BoardDetailBoardDeleteFailureCleared value)  boardDeleteFailureCleared,required TResult Function( BoardDetailRenameListRequested value)  renameListRequested,required TResult Function( BoardDetailListRenameFailureCleared value)  listRenameFailureCleared,required TResult Function( BoardDetailDeleteListRequested value)  deleteListRequested,required TResult Function( BoardDetailListDeleteFailureCleared value)  listDeleteFailureCleared,required TResult Function( BoardDetailUpdateCardRequested value)  updateCardRequested,required TResult Function( BoardDetailCardUpdateFailureCleared value)  cardUpdateFailureCleared,required TResult Function( BoardDetailDeleteCardRequested value)  deleteCardRequested,required TResult Function( BoardDetailCardDeleteFailureCleared value)  cardDeleteFailureCleared,required TResult Function( BoardDetailOrderActionRequested value)  orderActionRequested,}){
final _that = this;
switch (_that) {
case BoardDetailStarted():
return started(_that);case BoardDetailCreateListRequested():
return createListRequested(_that);case BoardDetailCreateCardRequested():
return createCardRequested(_that);case BoardDetailListFailureCleared():
return listFailureCleared(_that);case BoardDetailCardFailureCleared():
return cardFailureCleared(_that);case BoardDetailRenameBoardRequested():
return renameBoardRequested(_that);case BoardDetailBoardRenameFailureCleared():
return boardRenameFailureCleared(_that);case BoardDetailDeleteBoardRequested():
return deleteBoardRequested(_that);case BoardDetailBoardDeleteFailureCleared():
return boardDeleteFailureCleared(_that);case BoardDetailRenameListRequested():
return renameListRequested(_that);case BoardDetailListRenameFailureCleared():
return listRenameFailureCleared(_that);case BoardDetailDeleteListRequested():
return deleteListRequested(_that);case BoardDetailListDeleteFailureCleared():
return listDeleteFailureCleared(_that);case BoardDetailUpdateCardRequested():
return updateCardRequested(_that);case BoardDetailCardUpdateFailureCleared():
return cardUpdateFailureCleared(_that);case BoardDetailDeleteCardRequested():
return deleteCardRequested(_that);case BoardDetailCardDeleteFailureCleared():
return cardDeleteFailureCleared(_that);case BoardDetailOrderActionRequested():
return orderActionRequested(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( BoardDetailStarted value)?  started,TResult? Function( BoardDetailCreateListRequested value)?  createListRequested,TResult? Function( BoardDetailCreateCardRequested value)?  createCardRequested,TResult? Function( BoardDetailListFailureCleared value)?  listFailureCleared,TResult? Function( BoardDetailCardFailureCleared value)?  cardFailureCleared,TResult? Function( BoardDetailRenameBoardRequested value)?  renameBoardRequested,TResult? Function( BoardDetailBoardRenameFailureCleared value)?  boardRenameFailureCleared,TResult? Function( BoardDetailDeleteBoardRequested value)?  deleteBoardRequested,TResult? Function( BoardDetailBoardDeleteFailureCleared value)?  boardDeleteFailureCleared,TResult? Function( BoardDetailRenameListRequested value)?  renameListRequested,TResult? Function( BoardDetailListRenameFailureCleared value)?  listRenameFailureCleared,TResult? Function( BoardDetailDeleteListRequested value)?  deleteListRequested,TResult? Function( BoardDetailListDeleteFailureCleared value)?  listDeleteFailureCleared,TResult? Function( BoardDetailUpdateCardRequested value)?  updateCardRequested,TResult? Function( BoardDetailCardUpdateFailureCleared value)?  cardUpdateFailureCleared,TResult? Function( BoardDetailDeleteCardRequested value)?  deleteCardRequested,TResult? Function( BoardDetailCardDeleteFailureCleared value)?  cardDeleteFailureCleared,TResult? Function( BoardDetailOrderActionRequested value)?  orderActionRequested,}){
final _that = this;
switch (_that) {
case BoardDetailStarted() when started != null:
return started(_that);case BoardDetailCreateListRequested() when createListRequested != null:
return createListRequested(_that);case BoardDetailCreateCardRequested() when createCardRequested != null:
return createCardRequested(_that);case BoardDetailListFailureCleared() when listFailureCleared != null:
return listFailureCleared(_that);case BoardDetailCardFailureCleared() when cardFailureCleared != null:
return cardFailureCleared(_that);case BoardDetailRenameBoardRequested() when renameBoardRequested != null:
return renameBoardRequested(_that);case BoardDetailBoardRenameFailureCleared() when boardRenameFailureCleared != null:
return boardRenameFailureCleared(_that);case BoardDetailDeleteBoardRequested() when deleteBoardRequested != null:
return deleteBoardRequested(_that);case BoardDetailBoardDeleteFailureCleared() when boardDeleteFailureCleared != null:
return boardDeleteFailureCleared(_that);case BoardDetailRenameListRequested() when renameListRequested != null:
return renameListRequested(_that);case BoardDetailListRenameFailureCleared() when listRenameFailureCleared != null:
return listRenameFailureCleared(_that);case BoardDetailDeleteListRequested() when deleteListRequested != null:
return deleteListRequested(_that);case BoardDetailListDeleteFailureCleared() when listDeleteFailureCleared != null:
return listDeleteFailureCleared(_that);case BoardDetailUpdateCardRequested() when updateCardRequested != null:
return updateCardRequested(_that);case BoardDetailCardUpdateFailureCleared() when cardUpdateFailureCleared != null:
return cardUpdateFailureCleared(_that);case BoardDetailDeleteCardRequested() when deleteCardRequested != null:
return deleteCardRequested(_that);case BoardDetailCardDeleteFailureCleared() when cardDeleteFailureCleared != null:
return cardDeleteFailureCleared(_that);case BoardDetailOrderActionRequested() when orderActionRequested != null:
return orderActionRequested(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( UniqueId ownerId,  UniqueId boardId)?  started,TResult Function( String title)?  createListRequested,TResult Function( UniqueId listId,  String title,  String description)?  createCardRequested,TResult Function()?  listFailureCleared,TResult Function()?  cardFailureCleared,TResult Function( String title)?  renameBoardRequested,TResult Function()?  boardRenameFailureCleared,TResult Function()?  deleteBoardRequested,TResult Function()?  boardDeleteFailureCleared,TResult Function( UniqueId listId,  String title)?  renameListRequested,TResult Function()?  listRenameFailureCleared,TResult Function( UniqueId listId)?  deleteListRequested,TResult Function()?  listDeleteFailureCleared,TResult Function( UniqueId cardId,  String title,  String description)?  updateCardRequested,TResult Function()?  cardUpdateFailureCleared,TResult Function( UniqueId cardId)?  deleteCardRequested,TResult Function()?  cardDeleteFailureCleared,TResult Function( BoardOrderAction action)?  orderActionRequested,required TResult orElse(),}) {final _that = this;
switch (_that) {
case BoardDetailStarted() when started != null:
return started(_that.ownerId,_that.boardId);case BoardDetailCreateListRequested() when createListRequested != null:
return createListRequested(_that.title);case BoardDetailCreateCardRequested() when createCardRequested != null:
return createCardRequested(_that.listId,_that.title,_that.description);case BoardDetailListFailureCleared() when listFailureCleared != null:
return listFailureCleared();case BoardDetailCardFailureCleared() when cardFailureCleared != null:
return cardFailureCleared();case BoardDetailRenameBoardRequested() when renameBoardRequested != null:
return renameBoardRequested(_that.title);case BoardDetailBoardRenameFailureCleared() when boardRenameFailureCleared != null:
return boardRenameFailureCleared();case BoardDetailDeleteBoardRequested() when deleteBoardRequested != null:
return deleteBoardRequested();case BoardDetailBoardDeleteFailureCleared() when boardDeleteFailureCleared != null:
return boardDeleteFailureCleared();case BoardDetailRenameListRequested() when renameListRequested != null:
return renameListRequested(_that.listId,_that.title);case BoardDetailListRenameFailureCleared() when listRenameFailureCleared != null:
return listRenameFailureCleared();case BoardDetailDeleteListRequested() when deleteListRequested != null:
return deleteListRequested(_that.listId);case BoardDetailListDeleteFailureCleared() when listDeleteFailureCleared != null:
return listDeleteFailureCleared();case BoardDetailUpdateCardRequested() when updateCardRequested != null:
return updateCardRequested(_that.cardId,_that.title,_that.description);case BoardDetailCardUpdateFailureCleared() when cardUpdateFailureCleared != null:
return cardUpdateFailureCleared();case BoardDetailDeleteCardRequested() when deleteCardRequested != null:
return deleteCardRequested(_that.cardId);case BoardDetailCardDeleteFailureCleared() when cardDeleteFailureCleared != null:
return cardDeleteFailureCleared();case BoardDetailOrderActionRequested() when orderActionRequested != null:
return orderActionRequested(_that.action);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( UniqueId ownerId,  UniqueId boardId)  started,required TResult Function( String title)  createListRequested,required TResult Function( UniqueId listId,  String title,  String description)  createCardRequested,required TResult Function()  listFailureCleared,required TResult Function()  cardFailureCleared,required TResult Function( String title)  renameBoardRequested,required TResult Function()  boardRenameFailureCleared,required TResult Function()  deleteBoardRequested,required TResult Function()  boardDeleteFailureCleared,required TResult Function( UniqueId listId,  String title)  renameListRequested,required TResult Function()  listRenameFailureCleared,required TResult Function( UniqueId listId)  deleteListRequested,required TResult Function()  listDeleteFailureCleared,required TResult Function( UniqueId cardId,  String title,  String description)  updateCardRequested,required TResult Function()  cardUpdateFailureCleared,required TResult Function( UniqueId cardId)  deleteCardRequested,required TResult Function()  cardDeleteFailureCleared,required TResult Function( BoardOrderAction action)  orderActionRequested,}) {final _that = this;
switch (_that) {
case BoardDetailStarted():
return started(_that.ownerId,_that.boardId);case BoardDetailCreateListRequested():
return createListRequested(_that.title);case BoardDetailCreateCardRequested():
return createCardRequested(_that.listId,_that.title,_that.description);case BoardDetailListFailureCleared():
return listFailureCleared();case BoardDetailCardFailureCleared():
return cardFailureCleared();case BoardDetailRenameBoardRequested():
return renameBoardRequested(_that.title);case BoardDetailBoardRenameFailureCleared():
return boardRenameFailureCleared();case BoardDetailDeleteBoardRequested():
return deleteBoardRequested();case BoardDetailBoardDeleteFailureCleared():
return boardDeleteFailureCleared();case BoardDetailRenameListRequested():
return renameListRequested(_that.listId,_that.title);case BoardDetailListRenameFailureCleared():
return listRenameFailureCleared();case BoardDetailDeleteListRequested():
return deleteListRequested(_that.listId);case BoardDetailListDeleteFailureCleared():
return listDeleteFailureCleared();case BoardDetailUpdateCardRequested():
return updateCardRequested(_that.cardId,_that.title,_that.description);case BoardDetailCardUpdateFailureCleared():
return cardUpdateFailureCleared();case BoardDetailDeleteCardRequested():
return deleteCardRequested(_that.cardId);case BoardDetailCardDeleteFailureCleared():
return cardDeleteFailureCleared();case BoardDetailOrderActionRequested():
return orderActionRequested(_that.action);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( UniqueId ownerId,  UniqueId boardId)?  started,TResult? Function( String title)?  createListRequested,TResult? Function( UniqueId listId,  String title,  String description)?  createCardRequested,TResult? Function()?  listFailureCleared,TResult? Function()?  cardFailureCleared,TResult? Function( String title)?  renameBoardRequested,TResult? Function()?  boardRenameFailureCleared,TResult? Function()?  deleteBoardRequested,TResult? Function()?  boardDeleteFailureCleared,TResult? Function( UniqueId listId,  String title)?  renameListRequested,TResult? Function()?  listRenameFailureCleared,TResult? Function( UniqueId listId)?  deleteListRequested,TResult? Function()?  listDeleteFailureCleared,TResult? Function( UniqueId cardId,  String title,  String description)?  updateCardRequested,TResult? Function()?  cardUpdateFailureCleared,TResult? Function( UniqueId cardId)?  deleteCardRequested,TResult? Function()?  cardDeleteFailureCleared,TResult? Function( BoardOrderAction action)?  orderActionRequested,}) {final _that = this;
switch (_that) {
case BoardDetailStarted() when started != null:
return started(_that.ownerId,_that.boardId);case BoardDetailCreateListRequested() when createListRequested != null:
return createListRequested(_that.title);case BoardDetailCreateCardRequested() when createCardRequested != null:
return createCardRequested(_that.listId,_that.title,_that.description);case BoardDetailListFailureCleared() when listFailureCleared != null:
return listFailureCleared();case BoardDetailCardFailureCleared() when cardFailureCleared != null:
return cardFailureCleared();case BoardDetailRenameBoardRequested() when renameBoardRequested != null:
return renameBoardRequested(_that.title);case BoardDetailBoardRenameFailureCleared() when boardRenameFailureCleared != null:
return boardRenameFailureCleared();case BoardDetailDeleteBoardRequested() when deleteBoardRequested != null:
return deleteBoardRequested();case BoardDetailBoardDeleteFailureCleared() when boardDeleteFailureCleared != null:
return boardDeleteFailureCleared();case BoardDetailRenameListRequested() when renameListRequested != null:
return renameListRequested(_that.listId,_that.title);case BoardDetailListRenameFailureCleared() when listRenameFailureCleared != null:
return listRenameFailureCleared();case BoardDetailDeleteListRequested() when deleteListRequested != null:
return deleteListRequested(_that.listId);case BoardDetailListDeleteFailureCleared() when listDeleteFailureCleared != null:
return listDeleteFailureCleared();case BoardDetailUpdateCardRequested() when updateCardRequested != null:
return updateCardRequested(_that.cardId,_that.title,_that.description);case BoardDetailCardUpdateFailureCleared() when cardUpdateFailureCleared != null:
return cardUpdateFailureCleared();case BoardDetailDeleteCardRequested() when deleteCardRequested != null:
return deleteCardRequested(_that.cardId);case BoardDetailCardDeleteFailureCleared() when cardDeleteFailureCleared != null:
return cardDeleteFailureCleared();case BoardDetailOrderActionRequested() when orderActionRequested != null:
return orderActionRequested(_that.action);case _:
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


class BoardDetailCreateListRequested implements BoardDetailEvent {
  const BoardDetailCreateListRequested({required this.title});
  

 final  String title;

/// Create a copy of BoardDetailEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardDetailCreateListRequestedCopyWith<BoardDetailCreateListRequested> get copyWith => _$BoardDetailCreateListRequestedCopyWithImpl<BoardDetailCreateListRequested>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailCreateListRequested&&(identical(other.title, title) || other.title == title));
}


@override
int get hashCode {
    return Object.hash(runtimeType,title);
}

@override
String toString() {
    return 'BoardDetailEvent.createListRequested(title: $title)';
}


}

/// @nodoc
abstract mixin class $BoardDetailCreateListRequestedCopyWith<$Res> implements $BoardDetailEventCopyWith<$Res> {
  factory $BoardDetailCreateListRequestedCopyWith(BoardDetailCreateListRequested value, $Res Function(BoardDetailCreateListRequested) _then) = _$BoardDetailCreateListRequestedCopyWithImpl;
@useResult
$Res call({
 String title
});




}
/// @nodoc
class _$BoardDetailCreateListRequestedCopyWithImpl<$Res>
    implements $BoardDetailCreateListRequestedCopyWith<$Res> {
  _$BoardDetailCreateListRequestedCopyWithImpl(this._self, this._then);

  final BoardDetailCreateListRequested _self;
  final $Res Function(BoardDetailCreateListRequested) _then;

/// Create a copy of BoardDetailEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? title = null,}) {
  return _then(BoardDetailCreateListRequested(
title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class BoardDetailCreateCardRequested implements BoardDetailEvent {
  const BoardDetailCreateCardRequested({required this.listId, required this.title, required this.description});
  

 final  UniqueId listId;
 final  String title;
 final  String description;

/// Create a copy of BoardDetailEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardDetailCreateCardRequestedCopyWith<BoardDetailCreateCardRequested> get copyWith => _$BoardDetailCreateCardRequestedCopyWithImpl<BoardDetailCreateCardRequested>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailCreateCardRequested&&(identical(other.listId, listId) || other.listId == listId)&&(identical(other.title, title) || other.title == title)&&(identical(other.description, description) || other.description == description));
}


@override
int get hashCode {
    return Object.hash(runtimeType,listId,title,description);
}

@override
String toString() {
    return 'BoardDetailEvent.createCardRequested(listId: $listId, title: $title, description: $description)';
}


}

/// @nodoc
abstract mixin class $BoardDetailCreateCardRequestedCopyWith<$Res> implements $BoardDetailEventCopyWith<$Res> {
  factory $BoardDetailCreateCardRequestedCopyWith(BoardDetailCreateCardRequested value, $Res Function(BoardDetailCreateCardRequested) _then) = _$BoardDetailCreateCardRequestedCopyWithImpl;
@useResult
$Res call({
 UniqueId listId, String title, String description
});




}
/// @nodoc
class _$BoardDetailCreateCardRequestedCopyWithImpl<$Res>
    implements $BoardDetailCreateCardRequestedCopyWith<$Res> {
  _$BoardDetailCreateCardRequestedCopyWithImpl(this._self, this._then);

  final BoardDetailCreateCardRequested _self;
  final $Res Function(BoardDetailCreateCardRequested) _then;

/// Create a copy of BoardDetailEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? listId = null,Object? title = null,Object? description = null,}) {
  return _then(BoardDetailCreateCardRequested(
listId: null == listId ? _self.listId : listId // ignore: cast_nullable_to_non_nullable
as UniqueId,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class BoardDetailListFailureCleared implements BoardDetailEvent {
  const BoardDetailListFailureCleared();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailListFailureCleared);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BoardDetailEvent.listFailureCleared()';
}


}




/// @nodoc


class BoardDetailCardFailureCleared implements BoardDetailEvent {
  const BoardDetailCardFailureCleared();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailCardFailureCleared);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BoardDetailEvent.cardFailureCleared()';
}


}




/// @nodoc


class BoardDetailRenameBoardRequested implements BoardDetailEvent {
  const BoardDetailRenameBoardRequested({required this.title});
  

 final  String title;

/// Create a copy of BoardDetailEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardDetailRenameBoardRequestedCopyWith<BoardDetailRenameBoardRequested> get copyWith => _$BoardDetailRenameBoardRequestedCopyWithImpl<BoardDetailRenameBoardRequested>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailRenameBoardRequested&&(identical(other.title, title) || other.title == title));
}


@override
int get hashCode {
    return Object.hash(runtimeType,title);
}

@override
String toString() {
    return 'BoardDetailEvent.renameBoardRequested(title: $title)';
}


}

/// @nodoc
abstract mixin class $BoardDetailRenameBoardRequestedCopyWith<$Res> implements $BoardDetailEventCopyWith<$Res> {
  factory $BoardDetailRenameBoardRequestedCopyWith(BoardDetailRenameBoardRequested value, $Res Function(BoardDetailRenameBoardRequested) _then) = _$BoardDetailRenameBoardRequestedCopyWithImpl;
@useResult
$Res call({
 String title
});




}
/// @nodoc
class _$BoardDetailRenameBoardRequestedCopyWithImpl<$Res>
    implements $BoardDetailRenameBoardRequestedCopyWith<$Res> {
  _$BoardDetailRenameBoardRequestedCopyWithImpl(this._self, this._then);

  final BoardDetailRenameBoardRequested _self;
  final $Res Function(BoardDetailRenameBoardRequested) _then;

/// Create a copy of BoardDetailEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? title = null,}) {
  return _then(BoardDetailRenameBoardRequested(
title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class BoardDetailBoardRenameFailureCleared implements BoardDetailEvent {
  const BoardDetailBoardRenameFailureCleared();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailBoardRenameFailureCleared);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BoardDetailEvent.boardRenameFailureCleared()';
}


}




/// @nodoc


class BoardDetailDeleteBoardRequested implements BoardDetailEvent {
  const BoardDetailDeleteBoardRequested();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailDeleteBoardRequested);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BoardDetailEvent.deleteBoardRequested()';
}


}




/// @nodoc


class BoardDetailBoardDeleteFailureCleared implements BoardDetailEvent {
  const BoardDetailBoardDeleteFailureCleared();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailBoardDeleteFailureCleared);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BoardDetailEvent.boardDeleteFailureCleared()';
}


}




/// @nodoc


class BoardDetailRenameListRequested implements BoardDetailEvent {
  const BoardDetailRenameListRequested({required this.listId, required this.title});
  

 final  UniqueId listId;
 final  String title;

/// Create a copy of BoardDetailEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardDetailRenameListRequestedCopyWith<BoardDetailRenameListRequested> get copyWith => _$BoardDetailRenameListRequestedCopyWithImpl<BoardDetailRenameListRequested>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailRenameListRequested&&(identical(other.listId, listId) || other.listId == listId)&&(identical(other.title, title) || other.title == title));
}


@override
int get hashCode {
    return Object.hash(runtimeType,listId,title);
}

@override
String toString() {
    return 'BoardDetailEvent.renameListRequested(listId: $listId, title: $title)';
}


}

/// @nodoc
abstract mixin class $BoardDetailRenameListRequestedCopyWith<$Res> implements $BoardDetailEventCopyWith<$Res> {
  factory $BoardDetailRenameListRequestedCopyWith(BoardDetailRenameListRequested value, $Res Function(BoardDetailRenameListRequested) _then) = _$BoardDetailRenameListRequestedCopyWithImpl;
@useResult
$Res call({
 UniqueId listId, String title
});




}
/// @nodoc
class _$BoardDetailRenameListRequestedCopyWithImpl<$Res>
    implements $BoardDetailRenameListRequestedCopyWith<$Res> {
  _$BoardDetailRenameListRequestedCopyWithImpl(this._self, this._then);

  final BoardDetailRenameListRequested _self;
  final $Res Function(BoardDetailRenameListRequested) _then;

/// Create a copy of BoardDetailEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? listId = null,Object? title = null,}) {
  return _then(BoardDetailRenameListRequested(
listId: null == listId ? _self.listId : listId // ignore: cast_nullable_to_non_nullable
as UniqueId,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class BoardDetailListRenameFailureCleared implements BoardDetailEvent {
  const BoardDetailListRenameFailureCleared();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailListRenameFailureCleared);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BoardDetailEvent.listRenameFailureCleared()';
}


}




/// @nodoc


class BoardDetailDeleteListRequested implements BoardDetailEvent {
  const BoardDetailDeleteListRequested({required this.listId});
  

 final  UniqueId listId;

/// Create a copy of BoardDetailEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardDetailDeleteListRequestedCopyWith<BoardDetailDeleteListRequested> get copyWith => _$BoardDetailDeleteListRequestedCopyWithImpl<BoardDetailDeleteListRequested>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailDeleteListRequested&&(identical(other.listId, listId) || other.listId == listId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,listId);
}

@override
String toString() {
    return 'BoardDetailEvent.deleteListRequested(listId: $listId)';
}


}

/// @nodoc
abstract mixin class $BoardDetailDeleteListRequestedCopyWith<$Res> implements $BoardDetailEventCopyWith<$Res> {
  factory $BoardDetailDeleteListRequestedCopyWith(BoardDetailDeleteListRequested value, $Res Function(BoardDetailDeleteListRequested) _then) = _$BoardDetailDeleteListRequestedCopyWithImpl;
@useResult
$Res call({
 UniqueId listId
});




}
/// @nodoc
class _$BoardDetailDeleteListRequestedCopyWithImpl<$Res>
    implements $BoardDetailDeleteListRequestedCopyWith<$Res> {
  _$BoardDetailDeleteListRequestedCopyWithImpl(this._self, this._then);

  final BoardDetailDeleteListRequested _self;
  final $Res Function(BoardDetailDeleteListRequested) _then;

/// Create a copy of BoardDetailEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? listId = null,}) {
  return _then(BoardDetailDeleteListRequested(
listId: null == listId ? _self.listId : listId // ignore: cast_nullable_to_non_nullable
as UniqueId,
  ));
}


}

/// @nodoc


class BoardDetailListDeleteFailureCleared implements BoardDetailEvent {
  const BoardDetailListDeleteFailureCleared();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailListDeleteFailureCleared);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BoardDetailEvent.listDeleteFailureCleared()';
}


}




/// @nodoc


class BoardDetailUpdateCardRequested implements BoardDetailEvent {
  const BoardDetailUpdateCardRequested({required this.cardId, required this.title, required this.description});
  

 final  UniqueId cardId;
 final  String title;
 final  String description;

/// Create a copy of BoardDetailEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardDetailUpdateCardRequestedCopyWith<BoardDetailUpdateCardRequested> get copyWith => _$BoardDetailUpdateCardRequestedCopyWithImpl<BoardDetailUpdateCardRequested>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailUpdateCardRequested&&(identical(other.cardId, cardId) || other.cardId == cardId)&&(identical(other.title, title) || other.title == title)&&(identical(other.description, description) || other.description == description));
}


@override
int get hashCode {
    return Object.hash(runtimeType,cardId,title,description);
}

@override
String toString() {
    return 'BoardDetailEvent.updateCardRequested(cardId: $cardId, title: $title, description: $description)';
}


}

/// @nodoc
abstract mixin class $BoardDetailUpdateCardRequestedCopyWith<$Res> implements $BoardDetailEventCopyWith<$Res> {
  factory $BoardDetailUpdateCardRequestedCopyWith(BoardDetailUpdateCardRequested value, $Res Function(BoardDetailUpdateCardRequested) _then) = _$BoardDetailUpdateCardRequestedCopyWithImpl;
@useResult
$Res call({
 UniqueId cardId, String title, String description
});




}
/// @nodoc
class _$BoardDetailUpdateCardRequestedCopyWithImpl<$Res>
    implements $BoardDetailUpdateCardRequestedCopyWith<$Res> {
  _$BoardDetailUpdateCardRequestedCopyWithImpl(this._self, this._then);

  final BoardDetailUpdateCardRequested _self;
  final $Res Function(BoardDetailUpdateCardRequested) _then;

/// Create a copy of BoardDetailEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? cardId = null,Object? title = null,Object? description = null,}) {
  return _then(BoardDetailUpdateCardRequested(
cardId: null == cardId ? _self.cardId : cardId // ignore: cast_nullable_to_non_nullable
as UniqueId,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class BoardDetailCardUpdateFailureCleared implements BoardDetailEvent {
  const BoardDetailCardUpdateFailureCleared();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailCardUpdateFailureCleared);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BoardDetailEvent.cardUpdateFailureCleared()';
}


}




/// @nodoc


class BoardDetailDeleteCardRequested implements BoardDetailEvent {
  const BoardDetailDeleteCardRequested({required this.cardId});
  

 final  UniqueId cardId;

/// Create a copy of BoardDetailEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardDetailDeleteCardRequestedCopyWith<BoardDetailDeleteCardRequested> get copyWith => _$BoardDetailDeleteCardRequestedCopyWithImpl<BoardDetailDeleteCardRequested>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailDeleteCardRequested&&(identical(other.cardId, cardId) || other.cardId == cardId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,cardId);
}

@override
String toString() {
    return 'BoardDetailEvent.deleteCardRequested(cardId: $cardId)';
}


}

/// @nodoc
abstract mixin class $BoardDetailDeleteCardRequestedCopyWith<$Res> implements $BoardDetailEventCopyWith<$Res> {
  factory $BoardDetailDeleteCardRequestedCopyWith(BoardDetailDeleteCardRequested value, $Res Function(BoardDetailDeleteCardRequested) _then) = _$BoardDetailDeleteCardRequestedCopyWithImpl;
@useResult
$Res call({
 UniqueId cardId
});




}
/// @nodoc
class _$BoardDetailDeleteCardRequestedCopyWithImpl<$Res>
    implements $BoardDetailDeleteCardRequestedCopyWith<$Res> {
  _$BoardDetailDeleteCardRequestedCopyWithImpl(this._self, this._then);

  final BoardDetailDeleteCardRequested _self;
  final $Res Function(BoardDetailDeleteCardRequested) _then;

/// Create a copy of BoardDetailEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? cardId = null,}) {
  return _then(BoardDetailDeleteCardRequested(
cardId: null == cardId ? _self.cardId : cardId // ignore: cast_nullable_to_non_nullable
as UniqueId,
  ));
}


}

/// @nodoc


class BoardDetailCardDeleteFailureCleared implements BoardDetailEvent {
  const BoardDetailCardDeleteFailureCleared();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailCardDeleteFailureCleared);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BoardDetailEvent.cardDeleteFailureCleared()';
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

// dart format on
