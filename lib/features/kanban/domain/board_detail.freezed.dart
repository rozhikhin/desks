// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'board_detail.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BoardListWithCards {

 BoardList get list; List<KanbanCard> get cards;
/// Create a copy of BoardListWithCards
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardListWithCardsCopyWith<BoardListWithCards> get copyWith => _$BoardListWithCardsCopyWithImpl<BoardListWithCards>(this as BoardListWithCards, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BoardListWithCards;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardListWithCards&&(identical(other.list, _this.list) || other.list == _this.list)&&const DeepCollectionEquality().equals(other.cards, _this.cards));
}


@override
int get hashCode {
  final _this = this as BoardListWithCards;
  return Object.hash(runtimeType,_this.list,const DeepCollectionEquality().hash(_this.cards));
}

@override
String toString() {
  final _this = this as BoardListWithCards;
  return 'BoardListWithCards(list: ${_this.list}, cards: ${_this.cards})';
}


}

/// @nodoc
abstract mixin class $BoardListWithCardsCopyWith<$Res>  {
  factory $BoardListWithCardsCopyWith(BoardListWithCards value, $Res Function(BoardListWithCards) _then) = _$BoardListWithCardsCopyWithImpl;
@useResult
$Res call({
 BoardList list, List<KanbanCard> cards
});


$BoardListCopyWith<$Res> get list;

}
/// @nodoc
class _$BoardListWithCardsCopyWithImpl<$Res>
    implements $BoardListWithCardsCopyWith<$Res> {
  _$BoardListWithCardsCopyWithImpl(this._self, this._then);

  final BoardListWithCards _self;
  final $Res Function(BoardListWithCards) _then;

/// Create a copy of BoardListWithCards
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? list = null,Object? cards = null,}) {
  return _then(BoardListWithCards(
list: null == list ? _self.list : list // ignore: cast_nullable_to_non_nullable
as BoardList,cards: null == cards ? _self.cards : cards // ignore: cast_nullable_to_non_nullable
as List<KanbanCard>,
  ));
}
/// Create a copy of BoardListWithCards
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BoardListCopyWith<$Res> get list {
  
  return $BoardListCopyWith<$Res>(_self.list, (value) {
    return _then(_self.copyWith(list: value));
  });
}
}


/// Adds pattern-matching-related methods to [BoardListWithCards].
extension BoardListWithCardsPatterns on BoardListWithCards {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BoardListWithCards value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BoardListWithCards() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BoardListWithCards value)  $default,){
final _that = this;
switch (_that) {
case _BoardListWithCards():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BoardListWithCards value)?  $default,){
final _that = this;
switch (_that) {
case _BoardListWithCards() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( BoardList list,  List<KanbanCard> cards)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BoardListWithCards() when $default != null:
return $default(_that.list,_that.cards);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( BoardList list,  List<KanbanCard> cards)  $default,) {final _that = this;
switch (_that) {
case _BoardListWithCards():
return $default(_that.list,_that.cards);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( BoardList list,  List<KanbanCard> cards)?  $default,) {final _that = this;
switch (_that) {
case _BoardListWithCards() when $default != null:
return $default(_that.list,_that.cards);case _:
  return null;

}
}

}

/// @nodoc


class _BoardListWithCards implements BoardListWithCards {
  const _BoardListWithCards({required this.list, required  List<KanbanCard> cards}): _cards = cards;
  

@override final  BoardList list;
 final  List<KanbanCard> _cards;
@override List<KanbanCard> get cards {
  if (_cards is EqualUnmodifiableListView) return _cards;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_cards);
}


/// Create a copy of BoardListWithCards
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BoardListWithCardsCopyWith<_BoardListWithCards> get copyWith => __$BoardListWithCardsCopyWithImpl<_BoardListWithCards>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BoardListWithCards&&(identical(other.list, list) || other.list == list)&&const DeepCollectionEquality().equals(other.cards, _cards));
}


@override
int get hashCode {
    return Object.hash(runtimeType,list,const DeepCollectionEquality().hash(_cards));
}

@override
String toString() {
    return 'BoardListWithCards(list: $list, cards: $cards)';
}


}

/// @nodoc
abstract mixin class _$BoardListWithCardsCopyWith<$Res> implements $BoardListWithCardsCopyWith<$Res> {
  factory _$BoardListWithCardsCopyWith(_BoardListWithCards value, $Res Function(_BoardListWithCards) _then) = __$BoardListWithCardsCopyWithImpl;
@override @useResult
$Res call({
 BoardList list, List<KanbanCard> cards
});


@override $BoardListCopyWith<$Res> get list;

}
/// @nodoc
class __$BoardListWithCardsCopyWithImpl<$Res>
    implements _$BoardListWithCardsCopyWith<$Res> {
  __$BoardListWithCardsCopyWithImpl(this._self, this._then);

  final _BoardListWithCards _self;
  final $Res Function(_BoardListWithCards) _then;

/// Create a copy of BoardListWithCards
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? list = null,Object? cards = null,}) {
  return _then(_BoardListWithCards(
list: null == list ? _self.list : list // ignore: cast_nullable_to_non_nullable
as BoardList,cards: null == cards ? _self._cards : cards // ignore: cast_nullable_to_non_nullable
as List<KanbanCard>,
  ));
}

/// Create a copy of BoardListWithCards
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BoardListCopyWith<$Res> get list {
  
  return $BoardListCopyWith<$Res>(_self.list, (value) {
    return _then(_self.copyWith(list: value));
  });
}
}

/// @nodoc
mixin _$BoardDetail {

 Board get board; List<BoardListWithCards> get lists;
/// Create a copy of BoardDetail
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardDetailCopyWith<BoardDetail> get copyWith => _$BoardDetailCopyWithImpl<BoardDetail>(this as BoardDetail, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BoardDetail;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetail&&(identical(other.board, _this.board) || other.board == _this.board)&&const DeepCollectionEquality().equals(other.lists, _this.lists));
}


@override
int get hashCode {
  final _this = this as BoardDetail;
  return Object.hash(runtimeType,_this.board,const DeepCollectionEquality().hash(_this.lists));
}

@override
String toString() {
  final _this = this as BoardDetail;
  return 'BoardDetail(board: ${_this.board}, lists: ${_this.lists})';
}


}

/// @nodoc
abstract mixin class $BoardDetailCopyWith<$Res>  {
  factory $BoardDetailCopyWith(BoardDetail value, $Res Function(BoardDetail) _then) = _$BoardDetailCopyWithImpl;
@useResult
$Res call({
 Board board, List<BoardListWithCards> lists
});


$BoardCopyWith<$Res> get board;

}
/// @nodoc
class _$BoardDetailCopyWithImpl<$Res>
    implements $BoardDetailCopyWith<$Res> {
  _$BoardDetailCopyWithImpl(this._self, this._then);

  final BoardDetail _self;
  final $Res Function(BoardDetail) _then;

/// Create a copy of BoardDetail
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? board = null,Object? lists = null,}) {
  return _then(BoardDetail(
board: null == board ? _self.board : board // ignore: cast_nullable_to_non_nullable
as Board,lists: null == lists ? _self.lists : lists // ignore: cast_nullable_to_non_nullable
as List<BoardListWithCards>,
  ));
}
/// Create a copy of BoardDetail
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BoardCopyWith<$Res> get board {
  
  return $BoardCopyWith<$Res>(_self.board, (value) {
    return _then(_self.copyWith(board: value));
  });
}
}


/// Adds pattern-matching-related methods to [BoardDetail].
extension BoardDetailPatterns on BoardDetail {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BoardDetail value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BoardDetail() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BoardDetail value)  $default,){
final _that = this;
switch (_that) {
case _BoardDetail():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BoardDetail value)?  $default,){
final _that = this;
switch (_that) {
case _BoardDetail() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Board board,  List<BoardListWithCards> lists)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BoardDetail() when $default != null:
return $default(_that.board,_that.lists);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Board board,  List<BoardListWithCards> lists)  $default,) {final _that = this;
switch (_that) {
case _BoardDetail():
return $default(_that.board,_that.lists);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Board board,  List<BoardListWithCards> lists)?  $default,) {final _that = this;
switch (_that) {
case _BoardDetail() when $default != null:
return $default(_that.board,_that.lists);case _:
  return null;

}
}

}

/// @nodoc


class _BoardDetail implements BoardDetail {
  const _BoardDetail({required this.board, required  List<BoardListWithCards> lists}): _lists = lists;
  

@override final  Board board;
 final  List<BoardListWithCards> _lists;
@override List<BoardListWithCards> get lists {
  if (_lists is EqualUnmodifiableListView) return _lists;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_lists);
}


/// Create a copy of BoardDetail
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BoardDetailCopyWith<_BoardDetail> get copyWith => __$BoardDetailCopyWithImpl<_BoardDetail>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BoardDetail&&(identical(other.board, board) || other.board == board)&&const DeepCollectionEquality().equals(other.lists, _lists));
}


@override
int get hashCode {
    return Object.hash(runtimeType,board,const DeepCollectionEquality().hash(_lists));
}

@override
String toString() {
    return 'BoardDetail(board: $board, lists: $lists)';
}


}

/// @nodoc
abstract mixin class _$BoardDetailCopyWith<$Res> implements $BoardDetailCopyWith<$Res> {
  factory _$BoardDetailCopyWith(_BoardDetail value, $Res Function(_BoardDetail) _then) = __$BoardDetailCopyWithImpl;
@override @useResult
$Res call({
 Board board, List<BoardListWithCards> lists
});


@override $BoardCopyWith<$Res> get board;

}
/// @nodoc
class __$BoardDetailCopyWithImpl<$Res>
    implements _$BoardDetailCopyWith<$Res> {
  __$BoardDetailCopyWithImpl(this._self, this._then);

  final _BoardDetail _self;
  final $Res Function(_BoardDetail) _then;

/// Create a copy of BoardDetail
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? board = null,Object? lists = null,}) {
  return _then(_BoardDetail(
board: null == board ? _self.board : board // ignore: cast_nullable_to_non_nullable
as Board,lists: null == lists ? _self._lists : lists // ignore: cast_nullable_to_non_nullable
as List<BoardListWithCards>,
  ));
}

/// Create a copy of BoardDetail
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BoardCopyWith<$Res> get board {
  
  return $BoardCopyWith<$Res>(_self.board, (value) {
    return _then(_self.copyWith(board: value));
  });
}
}

/// @nodoc
mixin _$BoardWithLists {

 Board get board; List<BoardList> get lists;
/// Create a copy of BoardWithLists
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardWithListsCopyWith<BoardWithLists> get copyWith => _$BoardWithListsCopyWithImpl<BoardWithLists>(this as BoardWithLists, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BoardWithLists;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardWithLists&&(identical(other.board, _this.board) || other.board == _this.board)&&const DeepCollectionEquality().equals(other.lists, _this.lists));
}


@override
int get hashCode {
  final _this = this as BoardWithLists;
  return Object.hash(runtimeType,_this.board,const DeepCollectionEquality().hash(_this.lists));
}

@override
String toString() {
  final _this = this as BoardWithLists;
  return 'BoardWithLists(board: ${_this.board}, lists: ${_this.lists})';
}


}

/// @nodoc
abstract mixin class $BoardWithListsCopyWith<$Res>  {
  factory $BoardWithListsCopyWith(BoardWithLists value, $Res Function(BoardWithLists) _then) = _$BoardWithListsCopyWithImpl;
@useResult
$Res call({
 Board board, List<BoardList> lists
});


$BoardCopyWith<$Res> get board;

}
/// @nodoc
class _$BoardWithListsCopyWithImpl<$Res>
    implements $BoardWithListsCopyWith<$Res> {
  _$BoardWithListsCopyWithImpl(this._self, this._then);

  final BoardWithLists _self;
  final $Res Function(BoardWithLists) _then;

/// Create a copy of BoardWithLists
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? board = null,Object? lists = null,}) {
  return _then(BoardWithLists(
board: null == board ? _self.board : board // ignore: cast_nullable_to_non_nullable
as Board,lists: null == lists ? _self.lists : lists // ignore: cast_nullable_to_non_nullable
as List<BoardList>,
  ));
}
/// Create a copy of BoardWithLists
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BoardCopyWith<$Res> get board {
  
  return $BoardCopyWith<$Res>(_self.board, (value) {
    return _then(_self.copyWith(board: value));
  });
}
}


/// Adds pattern-matching-related methods to [BoardWithLists].
extension BoardWithListsPatterns on BoardWithLists {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BoardWithLists value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BoardWithLists() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BoardWithLists value)  $default,){
final _that = this;
switch (_that) {
case _BoardWithLists():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BoardWithLists value)?  $default,){
final _that = this;
switch (_that) {
case _BoardWithLists() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Board board,  List<BoardList> lists)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BoardWithLists() when $default != null:
return $default(_that.board,_that.lists);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Board board,  List<BoardList> lists)  $default,) {final _that = this;
switch (_that) {
case _BoardWithLists():
return $default(_that.board,_that.lists);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Board board,  List<BoardList> lists)?  $default,) {final _that = this;
switch (_that) {
case _BoardWithLists() when $default != null:
return $default(_that.board,_that.lists);case _:
  return null;

}
}

}

/// @nodoc


class _BoardWithLists implements BoardWithLists {
  const _BoardWithLists({required this.board, required  List<BoardList> lists}): _lists = lists;
  

@override final  Board board;
 final  List<BoardList> _lists;
@override List<BoardList> get lists {
  if (_lists is EqualUnmodifiableListView) return _lists;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_lists);
}


/// Create a copy of BoardWithLists
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BoardWithListsCopyWith<_BoardWithLists> get copyWith => __$BoardWithListsCopyWithImpl<_BoardWithLists>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BoardWithLists&&(identical(other.board, board) || other.board == board)&&const DeepCollectionEquality().equals(other.lists, _lists));
}


@override
int get hashCode {
    return Object.hash(runtimeType,board,const DeepCollectionEquality().hash(_lists));
}

@override
String toString() {
    return 'BoardWithLists(board: $board, lists: $lists)';
}


}

/// @nodoc
abstract mixin class _$BoardWithListsCopyWith<$Res> implements $BoardWithListsCopyWith<$Res> {
  factory _$BoardWithListsCopyWith(_BoardWithLists value, $Res Function(_BoardWithLists) _then) = __$BoardWithListsCopyWithImpl;
@override @useResult
$Res call({
 Board board, List<BoardList> lists
});


@override $BoardCopyWith<$Res> get board;

}
/// @nodoc
class __$BoardWithListsCopyWithImpl<$Res>
    implements _$BoardWithListsCopyWith<$Res> {
  __$BoardWithListsCopyWithImpl(this._self, this._then);

  final _BoardWithLists _self;
  final $Res Function(_BoardWithLists) _then;

/// Create a copy of BoardWithLists
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? board = null,Object? lists = null,}) {
  return _then(_BoardWithLists(
board: null == board ? _self.board : board // ignore: cast_nullable_to_non_nullable
as Board,lists: null == lists ? _self._lists : lists // ignore: cast_nullable_to_non_nullable
as List<BoardList>,
  ));
}

/// Create a copy of BoardWithLists
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BoardCopyWith<$Res> get board {
  
  return $BoardCopyWith<$Res>(_self.board, (value) {
    return _then(_self.copyWith(board: value));
  });
}
}

// dart format on
