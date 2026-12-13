// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'board_list.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BoardList {

 UniqueId get id; UniqueId get boardId; ListTitle get title; Position get position; BoardColor? get color;
/// Create a copy of BoardList
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardListCopyWith<BoardList> get copyWith => _$BoardListCopyWithImpl<BoardList>(this as BoardList, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BoardList;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardList&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.boardId, _this.boardId) || other.boardId == _this.boardId)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.position, _this.position) || other.position == _this.position)&&(identical(other.color, _this.color) || other.color == _this.color));
}


@override
int get hashCode {
  final _this = this as BoardList;
  return Object.hash(runtimeType,_this.id,_this.boardId,_this.title,_this.position,_this.color);
}

@override
String toString() {
  final _this = this as BoardList;
  return 'BoardList(id: ${_this.id}, boardId: ${_this.boardId}, title: ${_this.title}, position: ${_this.position}, color: ${_this.color})';
}


}

/// @nodoc
abstract mixin class $BoardListCopyWith<$Res>  {
  factory $BoardListCopyWith(BoardList value, $Res Function(BoardList) _then) = _$BoardListCopyWithImpl;
@useResult
$Res call({
 UniqueId id, UniqueId boardId, ListTitle title, Position position, BoardColor? color
});




}
/// @nodoc
class _$BoardListCopyWithImpl<$Res>
    implements $BoardListCopyWith<$Res> {
  _$BoardListCopyWithImpl(this._self, this._then);

  final BoardList _self;
  final $Res Function(BoardList) _then;

/// Create a copy of BoardList
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? boardId = null,Object? title = null,Object? position = null,Object? color = freezed,}) {
  return _then(BoardList(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as UniqueId,boardId: null == boardId ? _self.boardId : boardId // ignore: cast_nullable_to_non_nullable
as UniqueId,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as ListTitle,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as Position,color: freezed == color ? _self.color : color // ignore: cast_nullable_to_non_nullable
as BoardColor?,
  ));
}

}


/// Adds pattern-matching-related methods to [BoardList].
extension BoardListPatterns on BoardList {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BoardList value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BoardList() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BoardList value)  $default,){
final _that = this;
switch (_that) {
case _BoardList():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BoardList value)?  $default,){
final _that = this;
switch (_that) {
case _BoardList() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( UniqueId id,  UniqueId boardId,  ListTitle title,  Position position,  BoardColor? color)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BoardList() when $default != null:
return $default(_that.id,_that.boardId,_that.title,_that.position,_that.color);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( UniqueId id,  UniqueId boardId,  ListTitle title,  Position position,  BoardColor? color)  $default,) {final _that = this;
switch (_that) {
case _BoardList():
return $default(_that.id,_that.boardId,_that.title,_that.position,_that.color);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( UniqueId id,  UniqueId boardId,  ListTitle title,  Position position,  BoardColor? color)?  $default,) {final _that = this;
switch (_that) {
case _BoardList() when $default != null:
return $default(_that.id,_that.boardId,_that.title,_that.position,_that.color);case _:
  return null;

}
}

}

/// @nodoc


class _BoardList implements BoardList {
  const _BoardList({required this.id, required this.boardId, required this.title, required this.position, this.color});
  

@override final  UniqueId id;
@override final  UniqueId boardId;
@override final  ListTitle title;
@override final  Position position;
@override final  BoardColor? color;

/// Create a copy of BoardList
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BoardListCopyWith<_BoardList> get copyWith => __$BoardListCopyWithImpl<_BoardList>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BoardList&&(identical(other.id, id) || other.id == id)&&(identical(other.boardId, boardId) || other.boardId == boardId)&&(identical(other.title, title) || other.title == title)&&(identical(other.position, position) || other.position == position)&&(identical(other.color, color) || other.color == color));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,boardId,title,position,color);
}

@override
String toString() {
    return 'BoardList(id: $id, boardId: $boardId, title: $title, position: $position, color: $color)';
}


}

/// @nodoc
abstract mixin class _$BoardListCopyWith<$Res> implements $BoardListCopyWith<$Res> {
  factory _$BoardListCopyWith(_BoardList value, $Res Function(_BoardList) _then) = __$BoardListCopyWithImpl;
@override @useResult
$Res call({
 UniqueId id, UniqueId boardId, ListTitle title, Position position, BoardColor? color
});




}
/// @nodoc
class __$BoardListCopyWithImpl<$Res>
    implements _$BoardListCopyWith<$Res> {
  __$BoardListCopyWithImpl(this._self, this._then);

  final _BoardList _self;
  final $Res Function(_BoardList) _then;

/// Create a copy of BoardList
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? boardId = null,Object? title = null,Object? position = null,Object? color = freezed,}) {
  return _then(_BoardList(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as UniqueId,boardId: null == boardId ? _self.boardId : boardId // ignore: cast_nullable_to_non_nullable
as UniqueId,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as ListTitle,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as Position,color: freezed == color ? _self.color : color // ignore: cast_nullable_to_non_nullable
as BoardColor?,
  ));
}


}

// dart format on
