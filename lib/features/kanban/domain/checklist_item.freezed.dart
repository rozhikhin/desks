// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'checklist_item.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ChecklistItem {

 UniqueId get id; UniqueId get cardId; ChecklistItemTitle get title; bool get isCompleted; Position get position;
/// Create a copy of ChecklistItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ChecklistItemCopyWith<ChecklistItem> get copyWith => _$ChecklistItemCopyWithImpl<ChecklistItem>(this as ChecklistItem, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ChecklistItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChecklistItem&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.cardId, _this.cardId) || other.cardId == _this.cardId)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.isCompleted, _this.isCompleted) || other.isCompleted == _this.isCompleted)&&(identical(other.position, _this.position) || other.position == _this.position));
}


@override
int get hashCode {
  final _this = this as ChecklistItem;
  return Object.hash(runtimeType,_this.id,_this.cardId,_this.title,_this.isCompleted,_this.position);
}

@override
String toString() {
  final _this = this as ChecklistItem;
  return 'ChecklistItem(id: ${_this.id}, cardId: ${_this.cardId}, title: ${_this.title}, isCompleted: ${_this.isCompleted}, position: ${_this.position})';
}


}

/// @nodoc
abstract mixin class $ChecklistItemCopyWith<$Res>  {
  factory $ChecklistItemCopyWith(ChecklistItem value, $Res Function(ChecklistItem) _then) = _$ChecklistItemCopyWithImpl;
@useResult
$Res call({
 UniqueId id, UniqueId cardId, ChecklistItemTitle title, bool isCompleted, Position position
});




}
/// @nodoc
class _$ChecklistItemCopyWithImpl<$Res>
    implements $ChecklistItemCopyWith<$Res> {
  _$ChecklistItemCopyWithImpl(this._self, this._then);

  final ChecklistItem _self;
  final $Res Function(ChecklistItem) _then;

/// Create a copy of ChecklistItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? cardId = null,Object? title = null,Object? isCompleted = null,Object? position = null,}) {
  return _then(ChecklistItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as UniqueId,cardId: null == cardId ? _self.cardId : cardId // ignore: cast_nullable_to_non_nullable
as UniqueId,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as ChecklistItemTitle,isCompleted: null == isCompleted ? _self.isCompleted : isCompleted // ignore: cast_nullable_to_non_nullable
as bool,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as Position,
  ));
}

}


/// Adds pattern-matching-related methods to [ChecklistItem].
extension ChecklistItemPatterns on ChecklistItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ChecklistItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ChecklistItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ChecklistItem value)  $default,){
final _that = this;
switch (_that) {
case _ChecklistItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ChecklistItem value)?  $default,){
final _that = this;
switch (_that) {
case _ChecklistItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( UniqueId id,  UniqueId cardId,  ChecklistItemTitle title,  bool isCompleted,  Position position)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ChecklistItem() when $default != null:
return $default(_that.id,_that.cardId,_that.title,_that.isCompleted,_that.position);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( UniqueId id,  UniqueId cardId,  ChecklistItemTitle title,  bool isCompleted,  Position position)  $default,) {final _that = this;
switch (_that) {
case _ChecklistItem():
return $default(_that.id,_that.cardId,_that.title,_that.isCompleted,_that.position);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( UniqueId id,  UniqueId cardId,  ChecklistItemTitle title,  bool isCompleted,  Position position)?  $default,) {final _that = this;
switch (_that) {
case _ChecklistItem() when $default != null:
return $default(_that.id,_that.cardId,_that.title,_that.isCompleted,_that.position);case _:
  return null;

}
}

}

/// @nodoc


class _ChecklistItem implements ChecklistItem {
  const _ChecklistItem({required this.id, required this.cardId, required this.title, required this.isCompleted, required this.position});
  

@override final  UniqueId id;
@override final  UniqueId cardId;
@override final  ChecklistItemTitle title;
@override final  bool isCompleted;
@override final  Position position;

/// Create a copy of ChecklistItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ChecklistItemCopyWith<_ChecklistItem> get copyWith => __$ChecklistItemCopyWithImpl<_ChecklistItem>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ChecklistItem&&(identical(other.id, id) || other.id == id)&&(identical(other.cardId, cardId) || other.cardId == cardId)&&(identical(other.title, title) || other.title == title)&&(identical(other.isCompleted, isCompleted) || other.isCompleted == isCompleted)&&(identical(other.position, position) || other.position == position));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,cardId,title,isCompleted,position);
}

@override
String toString() {
    return 'ChecklistItem(id: $id, cardId: $cardId, title: $title, isCompleted: $isCompleted, position: $position)';
}


}

/// @nodoc
abstract mixin class _$ChecklistItemCopyWith<$Res> implements $ChecklistItemCopyWith<$Res> {
  factory _$ChecklistItemCopyWith(_ChecklistItem value, $Res Function(_ChecklistItem) _then) = __$ChecklistItemCopyWithImpl;
@override @useResult
$Res call({
 UniqueId id, UniqueId cardId, ChecklistItemTitle title, bool isCompleted, Position position
});




}
/// @nodoc
class __$ChecklistItemCopyWithImpl<$Res>
    implements _$ChecklistItemCopyWith<$Res> {
  __$ChecklistItemCopyWithImpl(this._self, this._then);

  final _ChecklistItem _self;
  final $Res Function(_ChecklistItem) _then;

/// Create a copy of ChecklistItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? cardId = null,Object? title = null,Object? isCompleted = null,Object? position = null,}) {
  return _then(_ChecklistItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as UniqueId,cardId: null == cardId ? _self.cardId : cardId // ignore: cast_nullable_to_non_nullable
as UniqueId,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as ChecklistItemTitle,isCompleted: null == isCompleted ? _self.isCompleted : isCompleted // ignore: cast_nullable_to_non_nullable
as bool,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as Position,
  ));
}


}

/// @nodoc
mixin _$ChecklistItemDraft {

 ChecklistItemTitle get title; bool get isCompleted;
/// Create a copy of ChecklistItemDraft
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ChecklistItemDraftCopyWith<ChecklistItemDraft> get copyWith => _$ChecklistItemDraftCopyWithImpl<ChecklistItemDraft>(this as ChecklistItemDraft, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ChecklistItemDraft;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChecklistItemDraft&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.isCompleted, _this.isCompleted) || other.isCompleted == _this.isCompleted));
}


@override
int get hashCode {
  final _this = this as ChecklistItemDraft;
  return Object.hash(runtimeType,_this.title,_this.isCompleted);
}

@override
String toString() {
  final _this = this as ChecklistItemDraft;
  return 'ChecklistItemDraft(title: ${_this.title}, isCompleted: ${_this.isCompleted})';
}


}

/// @nodoc
abstract mixin class $ChecklistItemDraftCopyWith<$Res>  {
  factory $ChecklistItemDraftCopyWith(ChecklistItemDraft value, $Res Function(ChecklistItemDraft) _then) = _$ChecklistItemDraftCopyWithImpl;
@useResult
$Res call({
 ChecklistItemTitle title, bool isCompleted
});




}
/// @nodoc
class _$ChecklistItemDraftCopyWithImpl<$Res>
    implements $ChecklistItemDraftCopyWith<$Res> {
  _$ChecklistItemDraftCopyWithImpl(this._self, this._then);

  final ChecklistItemDraft _self;
  final $Res Function(ChecklistItemDraft) _then;

/// Create a copy of ChecklistItemDraft
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? title = null,Object? isCompleted = null,}) {
  return _then(ChecklistItemDraft(
title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as ChecklistItemTitle,isCompleted: null == isCompleted ? _self.isCompleted : isCompleted // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [ChecklistItemDraft].
extension ChecklistItemDraftPatterns on ChecklistItemDraft {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ChecklistItemDraft value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ChecklistItemDraft() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ChecklistItemDraft value)  $default,){
final _that = this;
switch (_that) {
case _ChecklistItemDraft():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ChecklistItemDraft value)?  $default,){
final _that = this;
switch (_that) {
case _ChecklistItemDraft() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ChecklistItemTitle title,  bool isCompleted)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ChecklistItemDraft() when $default != null:
return $default(_that.title,_that.isCompleted);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ChecklistItemTitle title,  bool isCompleted)  $default,) {final _that = this;
switch (_that) {
case _ChecklistItemDraft():
return $default(_that.title,_that.isCompleted);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ChecklistItemTitle title,  bool isCompleted)?  $default,) {final _that = this;
switch (_that) {
case _ChecklistItemDraft() when $default != null:
return $default(_that.title,_that.isCompleted);case _:
  return null;

}
}

}

/// @nodoc


class _ChecklistItemDraft implements ChecklistItemDraft {
  const _ChecklistItemDraft({required this.title, this.isCompleted = false});
  

@override final  ChecklistItemTitle title;
@override@JsonKey() final  bool isCompleted;

/// Create a copy of ChecklistItemDraft
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ChecklistItemDraftCopyWith<_ChecklistItemDraft> get copyWith => __$ChecklistItemDraftCopyWithImpl<_ChecklistItemDraft>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ChecklistItemDraft&&(identical(other.title, title) || other.title == title)&&(identical(other.isCompleted, isCompleted) || other.isCompleted == isCompleted));
}


@override
int get hashCode {
    return Object.hash(runtimeType,title,isCompleted);
}

@override
String toString() {
    return 'ChecklistItemDraft(title: $title, isCompleted: $isCompleted)';
}


}

/// @nodoc
abstract mixin class _$ChecklistItemDraftCopyWith<$Res> implements $ChecklistItemDraftCopyWith<$Res> {
  factory _$ChecklistItemDraftCopyWith(_ChecklistItemDraft value, $Res Function(_ChecklistItemDraft) _then) = __$ChecklistItemDraftCopyWithImpl;
@override @useResult
$Res call({
 ChecklistItemTitle title, bool isCompleted
});




}
/// @nodoc
class __$ChecklistItemDraftCopyWithImpl<$Res>
    implements _$ChecklistItemDraftCopyWith<$Res> {
  __$ChecklistItemDraftCopyWithImpl(this._self, this._then);

  final _ChecklistItemDraft _self;
  final $Res Function(_ChecklistItemDraft) _then;

/// Create a copy of ChecklistItemDraft
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? title = null,Object? isCompleted = null,}) {
  return _then(_ChecklistItemDraft(
title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as ChecklistItemTitle,isCompleted: null == isCompleted ? _self.isCompleted : isCompleted // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
