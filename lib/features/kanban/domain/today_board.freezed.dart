// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'today_board.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TodayBoardColumn {

 Board get board; List<KanbanCard> get cards;
/// Create a copy of TodayBoardColumn
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TodayBoardColumnCopyWith<TodayBoardColumn> get copyWith => _$TodayBoardColumnCopyWithImpl<TodayBoardColumn>(this as TodayBoardColumn, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TodayBoardColumn;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TodayBoardColumn&&(identical(other.board, _this.board) || other.board == _this.board)&&const DeepCollectionEquality().equals(other.cards, _this.cards));
}


@override
int get hashCode {
  final _this = this as TodayBoardColumn;
  return Object.hash(runtimeType,_this.board,const DeepCollectionEquality().hash(_this.cards));
}

@override
String toString() {
  final _this = this as TodayBoardColumn;
  return 'TodayBoardColumn(board: ${_this.board}, cards: ${_this.cards})';
}


}

/// @nodoc
abstract mixin class $TodayBoardColumnCopyWith<$Res>  {
  factory $TodayBoardColumnCopyWith(TodayBoardColumn value, $Res Function(TodayBoardColumn) _then) = _$TodayBoardColumnCopyWithImpl;
@useResult
$Res call({
 Board board, List<KanbanCard> cards
});


$BoardCopyWith<$Res> get board;

}
/// @nodoc
class _$TodayBoardColumnCopyWithImpl<$Res>
    implements $TodayBoardColumnCopyWith<$Res> {
  _$TodayBoardColumnCopyWithImpl(this._self, this._then);

  final TodayBoardColumn _self;
  final $Res Function(TodayBoardColumn) _then;

/// Create a copy of TodayBoardColumn
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? board = null,Object? cards = null,}) {
  return _then(TodayBoardColumn(
board: null == board ? _self.board : board // ignore: cast_nullable_to_non_nullable
as Board,cards: null == cards ? _self.cards : cards // ignore: cast_nullable_to_non_nullable
as List<KanbanCard>,
  ));
}
/// Create a copy of TodayBoardColumn
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BoardCopyWith<$Res> get board {
  
  return $BoardCopyWith<$Res>(_self.board, (value) {
    return _then(_self.copyWith(board: value));
  });
}
}


/// Adds pattern-matching-related methods to [TodayBoardColumn].
extension TodayBoardColumnPatterns on TodayBoardColumn {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TodayBoardColumn value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TodayBoardColumn() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TodayBoardColumn value)  $default,){
final _that = this;
switch (_that) {
case _TodayBoardColumn():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TodayBoardColumn value)?  $default,){
final _that = this;
switch (_that) {
case _TodayBoardColumn() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Board board,  List<KanbanCard> cards)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TodayBoardColumn() when $default != null:
return $default(_that.board,_that.cards);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Board board,  List<KanbanCard> cards)  $default,) {final _that = this;
switch (_that) {
case _TodayBoardColumn():
return $default(_that.board,_that.cards);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Board board,  List<KanbanCard> cards)?  $default,) {final _that = this;
switch (_that) {
case _TodayBoardColumn() when $default != null:
return $default(_that.board,_that.cards);case _:
  return null;

}
}

}

/// @nodoc


class _TodayBoardColumn implements TodayBoardColumn {
  const _TodayBoardColumn({required this.board, required  List<KanbanCard> cards}): _cards = cards;
  

@override final  Board board;
 final  List<KanbanCard> _cards;
@override List<KanbanCard> get cards {
  if (_cards is EqualUnmodifiableListView) return _cards;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_cards);
}


/// Create a copy of TodayBoardColumn
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TodayBoardColumnCopyWith<_TodayBoardColumn> get copyWith => __$TodayBoardColumnCopyWithImpl<_TodayBoardColumn>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TodayBoardColumn&&(identical(other.board, board) || other.board == board)&&const DeepCollectionEquality().equals(other.cards, _cards));
}


@override
int get hashCode {
    return Object.hash(runtimeType,board,const DeepCollectionEquality().hash(_cards));
}

@override
String toString() {
    return 'TodayBoardColumn(board: $board, cards: $cards)';
}


}

/// @nodoc
abstract mixin class _$TodayBoardColumnCopyWith<$Res> implements $TodayBoardColumnCopyWith<$Res> {
  factory _$TodayBoardColumnCopyWith(_TodayBoardColumn value, $Res Function(_TodayBoardColumn) _then) = __$TodayBoardColumnCopyWithImpl;
@override @useResult
$Res call({
 Board board, List<KanbanCard> cards
});


@override $BoardCopyWith<$Res> get board;

}
/// @nodoc
class __$TodayBoardColumnCopyWithImpl<$Res>
    implements _$TodayBoardColumnCopyWith<$Res> {
  __$TodayBoardColumnCopyWithImpl(this._self, this._then);

  final _TodayBoardColumn _self;
  final $Res Function(_TodayBoardColumn) _then;

/// Create a copy of TodayBoardColumn
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? board = null,Object? cards = null,}) {
  return _then(_TodayBoardColumn(
board: null == board ? _self.board : board // ignore: cast_nullable_to_non_nullable
as Board,cards: null == cards ? _self._cards : cards // ignore: cast_nullable_to_non_nullable
as List<KanbanCard>,
  ));
}

/// Create a copy of TodayBoardColumn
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
mixin _$TodayBoard {

 List<TodayBoardColumn> get columns;
/// Create a copy of TodayBoard
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TodayBoardCopyWith<TodayBoard> get copyWith => _$TodayBoardCopyWithImpl<TodayBoard>(this as TodayBoard, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TodayBoard;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TodayBoard&&const DeepCollectionEquality().equals(other.columns, _this.columns));
}


@override
int get hashCode {
  final _this = this as TodayBoard;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.columns));
}

@override
String toString() {
  final _this = this as TodayBoard;
  return 'TodayBoard(columns: ${_this.columns})';
}


}

/// @nodoc
abstract mixin class $TodayBoardCopyWith<$Res>  {
  factory $TodayBoardCopyWith(TodayBoard value, $Res Function(TodayBoard) _then) = _$TodayBoardCopyWithImpl;
@useResult
$Res call({
 List<TodayBoardColumn> columns
});




}
/// @nodoc
class _$TodayBoardCopyWithImpl<$Res>
    implements $TodayBoardCopyWith<$Res> {
  _$TodayBoardCopyWithImpl(this._self, this._then);

  final TodayBoard _self;
  final $Res Function(TodayBoard) _then;

/// Create a copy of TodayBoard
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? columns = null,}) {
  return _then(TodayBoard(
columns: null == columns ? _self.columns : columns // ignore: cast_nullable_to_non_nullable
as List<TodayBoardColumn>,
  ));
}

}


/// Adds pattern-matching-related methods to [TodayBoard].
extension TodayBoardPatterns on TodayBoard {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TodayBoard value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TodayBoard() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TodayBoard value)  $default,){
final _that = this;
switch (_that) {
case _TodayBoard():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TodayBoard value)?  $default,){
final _that = this;
switch (_that) {
case _TodayBoard() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<TodayBoardColumn> columns)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TodayBoard() when $default != null:
return $default(_that.columns);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<TodayBoardColumn> columns)  $default,) {final _that = this;
switch (_that) {
case _TodayBoard():
return $default(_that.columns);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<TodayBoardColumn> columns)?  $default,) {final _that = this;
switch (_that) {
case _TodayBoard() when $default != null:
return $default(_that.columns);case _:
  return null;

}
}

}

/// @nodoc


class _TodayBoard extends TodayBoard {
  const _TodayBoard({required  List<TodayBoardColumn> columns}): _columns = columns,super._();
  

 final  List<TodayBoardColumn> _columns;
@override List<TodayBoardColumn> get columns {
  if (_columns is EqualUnmodifiableListView) return _columns;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_columns);
}


/// Create a copy of TodayBoard
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TodayBoardCopyWith<_TodayBoard> get copyWith => __$TodayBoardCopyWithImpl<_TodayBoard>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TodayBoard&&const DeepCollectionEquality().equals(other.columns, _columns));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_columns));
}

@override
String toString() {
    return 'TodayBoard(columns: $columns)';
}


}

/// @nodoc
abstract mixin class _$TodayBoardCopyWith<$Res> implements $TodayBoardCopyWith<$Res> {
  factory _$TodayBoardCopyWith(_TodayBoard value, $Res Function(_TodayBoard) _then) = __$TodayBoardCopyWithImpl;
@override @useResult
$Res call({
 List<TodayBoardColumn> columns
});




}
/// @nodoc
class __$TodayBoardCopyWithImpl<$Res>
    implements _$TodayBoardCopyWith<$Res> {
  __$TodayBoardCopyWithImpl(this._self, this._then);

  final _TodayBoard _self;
  final $Res Function(_TodayBoard) _then;

/// Create a copy of TodayBoard
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? columns = null,}) {
  return _then(_TodayBoard(
columns: null == columns ? _self._columns : columns // ignore: cast_nullable_to_non_nullable
as List<TodayBoardColumn>,
  ));
}


}

// dart format on
