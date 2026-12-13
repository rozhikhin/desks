// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'card_checklist_cubit.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CardChecklistState {

 List<ChecklistItem> get items; bool get isMutating; KanbanFailure? get failure;
/// Create a copy of CardChecklistState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CardChecklistStateCopyWith<CardChecklistState> get copyWith => _$CardChecklistStateCopyWithImpl<CardChecklistState>(this as CardChecklistState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CardChecklistState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CardChecklistState&&const DeepCollectionEquality().equals(other.items, _this.items)&&(identical(other.isMutating, _this.isMutating) || other.isMutating == _this.isMutating)&&(identical(other.failure, _this.failure) || other.failure == _this.failure));
}


@override
int get hashCode {
  final _this = this as CardChecklistState;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.items),_this.isMutating,_this.failure);
}

@override
String toString() {
  final _this = this as CardChecklistState;
  return 'CardChecklistState(items: ${_this.items}, isMutating: ${_this.isMutating}, failure: ${_this.failure})';
}


}

/// @nodoc
abstract mixin class $CardChecklistStateCopyWith<$Res>  {
  factory $CardChecklistStateCopyWith(CardChecklistState value, $Res Function(CardChecklistState) _then) = _$CardChecklistStateCopyWithImpl;
@useResult
$Res call({
 List<ChecklistItem> items, bool isMutating, KanbanFailure? failure
});


$KanbanFailureCopyWith<$Res>? get failure;

}
/// @nodoc
class _$CardChecklistStateCopyWithImpl<$Res>
    implements $CardChecklistStateCopyWith<$Res> {
  _$CardChecklistStateCopyWithImpl(this._self, this._then);

  final CardChecklistState _self;
  final $Res Function(CardChecklistState) _then;

/// Create a copy of CardChecklistState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? items = null,Object? isMutating = null,Object? failure = freezed,}) {
  return _then(CardChecklistState(
items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<ChecklistItem>,isMutating: null == isMutating ? _self.isMutating : isMutating // ignore: cast_nullable_to_non_nullable
as bool,failure: freezed == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as KanbanFailure?,
  ));
}
/// Create a copy of CardChecklistState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$KanbanFailureCopyWith<$Res>? get failure {
    if (_self.failure == null) {
    return null;
  }

  return $KanbanFailureCopyWith<$Res>(_self.failure!, (value) {
    return _then(_self.copyWith(failure: value));
  });
}
}


/// Adds pattern-matching-related methods to [CardChecklistState].
extension CardChecklistStatePatterns on CardChecklistState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CardChecklistState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CardChecklistState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CardChecklistState value)  $default,){
final _that = this;
switch (_that) {
case _CardChecklistState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CardChecklistState value)?  $default,){
final _that = this;
switch (_that) {
case _CardChecklistState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<ChecklistItem> items,  bool isMutating,  KanbanFailure? failure)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CardChecklistState() when $default != null:
return $default(_that.items,_that.isMutating,_that.failure);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<ChecklistItem> items,  bool isMutating,  KanbanFailure? failure)  $default,) {final _that = this;
switch (_that) {
case _CardChecklistState():
return $default(_that.items,_that.isMutating,_that.failure);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<ChecklistItem> items,  bool isMutating,  KanbanFailure? failure)?  $default,) {final _that = this;
switch (_that) {
case _CardChecklistState() when $default != null:
return $default(_that.items,_that.isMutating,_that.failure);case _:
  return null;

}
}

}

/// @nodoc


class _CardChecklistState extends CardChecklistState {
  const _CardChecklistState({required  List<ChecklistItem> items, this.isMutating = false, this.failure}): _items = items,super._();
  

 final  List<ChecklistItem> _items;
@override List<ChecklistItem> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}

@override@JsonKey() final  bool isMutating;
@override final  KanbanFailure? failure;

/// Create a copy of CardChecklistState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CardChecklistStateCopyWith<_CardChecklistState> get copyWith => __$CardChecklistStateCopyWithImpl<_CardChecklistState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CardChecklistState&&const DeepCollectionEquality().equals(other.items, _items)&&(identical(other.isMutating, isMutating) || other.isMutating == isMutating)&&(identical(other.failure, failure) || other.failure == failure));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_items),isMutating,failure);
}

@override
String toString() {
    return 'CardChecklistState(items: $items, isMutating: $isMutating, failure: $failure)';
}


}

/// @nodoc
abstract mixin class _$CardChecklistStateCopyWith<$Res> implements $CardChecklistStateCopyWith<$Res> {
  factory _$CardChecklistStateCopyWith(_CardChecklistState value, $Res Function(_CardChecklistState) _then) = __$CardChecklistStateCopyWithImpl;
@override @useResult
$Res call({
 List<ChecklistItem> items, bool isMutating, KanbanFailure? failure
});


@override $KanbanFailureCopyWith<$Res>? get failure;

}
/// @nodoc
class __$CardChecklistStateCopyWithImpl<$Res>
    implements _$CardChecklistStateCopyWith<$Res> {
  __$CardChecklistStateCopyWithImpl(this._self, this._then);

  final _CardChecklistState _self;
  final $Res Function(_CardChecklistState) _then;

/// Create a copy of CardChecklistState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? items = null,Object? isMutating = null,Object? failure = freezed,}) {
  return _then(_CardChecklistState(
items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<ChecklistItem>,isMutating: null == isMutating ? _self.isMutating : isMutating // ignore: cast_nullable_to_non_nullable
as bool,failure: freezed == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as KanbanFailure?,
  ));
}

/// Create a copy of CardChecklistState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$KanbanFailureCopyWith<$Res>? get failure {
    if (_self.failure == null) {
    return null;
  }

  return $KanbanFailureCopyWith<$Res>(_self.failure!, (value) {
    return _then(_self.copyWith(failure: value));
  });
}
}

// dart format on
