// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'kanban_card.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$KanbanCard {

 UniqueId get id; UniqueId get listId; CardTitle get title; CardDescription get description; Position get position; DateTime get createdAt; BoardColor? get color; List<ChecklistItem> get checklistItems;
/// Create a copy of KanbanCard
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$KanbanCardCopyWith<KanbanCard> get copyWith => _$KanbanCardCopyWithImpl<KanbanCard>(this as KanbanCard, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as KanbanCard;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is KanbanCard&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.listId, _this.listId) || other.listId == _this.listId)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.position, _this.position) || other.position == _this.position)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.color, _this.color) || other.color == _this.color)&&const DeepCollectionEquality().equals(other.checklistItems, _this.checklistItems));
}


@override
int get hashCode {
  final _this = this as KanbanCard;
  return Object.hash(runtimeType,_this.id,_this.listId,_this.title,_this.description,_this.position,_this.createdAt,_this.color,const DeepCollectionEquality().hash(_this.checklistItems));
}

@override
String toString() {
  final _this = this as KanbanCard;
  return 'KanbanCard(id: ${_this.id}, listId: ${_this.listId}, title: ${_this.title}, description: ${_this.description}, position: ${_this.position}, createdAt: ${_this.createdAt}, color: ${_this.color}, checklistItems: ${_this.checklistItems})';
}


}

/// @nodoc
abstract mixin class $KanbanCardCopyWith<$Res>  {
  factory $KanbanCardCopyWith(KanbanCard value, $Res Function(KanbanCard) _then) = _$KanbanCardCopyWithImpl;
@useResult
$Res call({
 UniqueId id, UniqueId listId, CardTitle title, CardDescription description, Position position, DateTime createdAt, BoardColor? color, List<ChecklistItem> checklistItems
});




}
/// @nodoc
class _$KanbanCardCopyWithImpl<$Res>
    implements $KanbanCardCopyWith<$Res> {
  _$KanbanCardCopyWithImpl(this._self, this._then);

  final KanbanCard _self;
  final $Res Function(KanbanCard) _then;

/// Create a copy of KanbanCard
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? listId = null,Object? title = null,Object? description = null,Object? position = null,Object? createdAt = null,Object? color = freezed,Object? checklistItems = null,}) {
  return _then(KanbanCard(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as UniqueId,listId: null == listId ? _self.listId : listId // ignore: cast_nullable_to_non_nullable
as UniqueId,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as CardTitle,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as CardDescription,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as Position,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,color: freezed == color ? _self.color : color // ignore: cast_nullable_to_non_nullable
as BoardColor?,checklistItems: null == checklistItems ? _self.checklistItems : checklistItems // ignore: cast_nullable_to_non_nullable
as List<ChecklistItem>,
  ));
}

}


/// Adds pattern-matching-related methods to [KanbanCard].
extension KanbanCardPatterns on KanbanCard {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _KanbanCard value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _KanbanCard() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _KanbanCard value)  $default,){
final _that = this;
switch (_that) {
case _KanbanCard():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _KanbanCard value)?  $default,){
final _that = this;
switch (_that) {
case _KanbanCard() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( UniqueId id,  UniqueId listId,  CardTitle title,  CardDescription description,  Position position,  DateTime createdAt,  BoardColor? color,  List<ChecklistItem> checklistItems)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _KanbanCard() when $default != null:
return $default(_that.id,_that.listId,_that.title,_that.description,_that.position,_that.createdAt,_that.color,_that.checklistItems);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( UniqueId id,  UniqueId listId,  CardTitle title,  CardDescription description,  Position position,  DateTime createdAt,  BoardColor? color,  List<ChecklistItem> checklistItems)  $default,) {final _that = this;
switch (_that) {
case _KanbanCard():
return $default(_that.id,_that.listId,_that.title,_that.description,_that.position,_that.createdAt,_that.color,_that.checklistItems);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( UniqueId id,  UniqueId listId,  CardTitle title,  CardDescription description,  Position position,  DateTime createdAt,  BoardColor? color,  List<ChecklistItem> checklistItems)?  $default,) {final _that = this;
switch (_that) {
case _KanbanCard() when $default != null:
return $default(_that.id,_that.listId,_that.title,_that.description,_that.position,_that.createdAt,_that.color,_that.checklistItems);case _:
  return null;

}
}

}

/// @nodoc


class _KanbanCard extends KanbanCard {
  const _KanbanCard({required this.id, required this.listId, required this.title, required this.description, required this.position, required this.createdAt, this.color,  List<ChecklistItem> checklistItems = const <ChecklistItem>[]}): _checklistItems = checklistItems,super._();
  

@override final  UniqueId id;
@override final  UniqueId listId;
@override final  CardTitle title;
@override final  CardDescription description;
@override final  Position position;
@override final  DateTime createdAt;
@override final  BoardColor? color;
 final  List<ChecklistItem> _checklistItems;
@override@JsonKey() List<ChecklistItem> get checklistItems {
  if (_checklistItems is EqualUnmodifiableListView) return _checklistItems;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_checklistItems);
}


/// Create a copy of KanbanCard
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$KanbanCardCopyWith<_KanbanCard> get copyWith => __$KanbanCardCopyWithImpl<_KanbanCard>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _KanbanCard&&(identical(other.id, id) || other.id == id)&&(identical(other.listId, listId) || other.listId == listId)&&(identical(other.title, title) || other.title == title)&&(identical(other.description, description) || other.description == description)&&(identical(other.position, position) || other.position == position)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.color, color) || other.color == color)&&const DeepCollectionEquality().equals(other.checklistItems, _checklistItems));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,listId,title,description,position,createdAt,color,const DeepCollectionEquality().hash(_checklistItems));
}

@override
String toString() {
    return 'KanbanCard(id: $id, listId: $listId, title: $title, description: $description, position: $position, createdAt: $createdAt, color: $color, checklistItems: $checklistItems)';
}


}

/// @nodoc
abstract mixin class _$KanbanCardCopyWith<$Res> implements $KanbanCardCopyWith<$Res> {
  factory _$KanbanCardCopyWith(_KanbanCard value, $Res Function(_KanbanCard) _then) = __$KanbanCardCopyWithImpl;
@override @useResult
$Res call({
 UniqueId id, UniqueId listId, CardTitle title, CardDescription description, Position position, DateTime createdAt, BoardColor? color, List<ChecklistItem> checklistItems
});




}
/// @nodoc
class __$KanbanCardCopyWithImpl<$Res>
    implements _$KanbanCardCopyWith<$Res> {
  __$KanbanCardCopyWithImpl(this._self, this._then);

  final _KanbanCard _self;
  final $Res Function(_KanbanCard) _then;

/// Create a copy of KanbanCard
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? listId = null,Object? title = null,Object? description = null,Object? position = null,Object? createdAt = null,Object? color = freezed,Object? checklistItems = null,}) {
  return _then(_KanbanCard(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as UniqueId,listId: null == listId ? _self.listId : listId // ignore: cast_nullable_to_non_nullable
as UniqueId,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as CardTitle,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as CardDescription,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as Position,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,color: freezed == color ? _self.color : color // ignore: cast_nullable_to_non_nullable
as BoardColor?,checklistItems: null == checklistItems ? _self._checklistItems : checklistItems // ignore: cast_nullable_to_non_nullable
as List<ChecklistItem>,
  ));
}


}

// dart format on
