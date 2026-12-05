// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'position_calculator.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PositionPlacement {

 Position get targetPosition; List<Position>? get renumberedNeighborPositions;
/// Create a copy of PositionPlacement
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PositionPlacementCopyWith<PositionPlacement> get copyWith => _$PositionPlacementCopyWithImpl<PositionPlacement>(this as PositionPlacement, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PositionPlacement;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PositionPlacement&&(identical(other.targetPosition, _this.targetPosition) || other.targetPosition == _this.targetPosition)&&const DeepCollectionEquality().equals(other.renumberedNeighborPositions, _this.renumberedNeighborPositions));
}


@override
int get hashCode {
  final _this = this as PositionPlacement;
  return Object.hash(runtimeType,_this.targetPosition,const DeepCollectionEquality().hash(_this.renumberedNeighborPositions));
}

@override
String toString() {
  final _this = this as PositionPlacement;
  return 'PositionPlacement(targetPosition: ${_this.targetPosition}, renumberedNeighborPositions: ${_this.renumberedNeighborPositions})';
}


}

/// @nodoc
abstract mixin class $PositionPlacementCopyWith<$Res>  {
  factory $PositionPlacementCopyWith(PositionPlacement value, $Res Function(PositionPlacement) _then) = _$PositionPlacementCopyWithImpl;
@useResult
$Res call({
 Position targetPosition, List<Position>? renumberedNeighborPositions
});




}
/// @nodoc
class _$PositionPlacementCopyWithImpl<$Res>
    implements $PositionPlacementCopyWith<$Res> {
  _$PositionPlacementCopyWithImpl(this._self, this._then);

  final PositionPlacement _self;
  final $Res Function(PositionPlacement) _then;

/// Create a copy of PositionPlacement
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? targetPosition = null,Object? renumberedNeighborPositions = freezed,}) {
  return _then(PositionPlacement(
targetPosition: null == targetPosition ? _self.targetPosition : targetPosition // ignore: cast_nullable_to_non_nullable
as Position,renumberedNeighborPositions: freezed == renumberedNeighborPositions ? _self.renumberedNeighborPositions : renumberedNeighborPositions // ignore: cast_nullable_to_non_nullable
as List<Position>?,
  ));
}

}


/// Adds pattern-matching-related methods to [PositionPlacement].
extension PositionPlacementPatterns on PositionPlacement {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PositionPlacement value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PositionPlacement() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PositionPlacement value)  $default,){
final _that = this;
switch (_that) {
case _PositionPlacement():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PositionPlacement value)?  $default,){
final _that = this;
switch (_that) {
case _PositionPlacement() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Position targetPosition,  List<Position>? renumberedNeighborPositions)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PositionPlacement() when $default != null:
return $default(_that.targetPosition,_that.renumberedNeighborPositions);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Position targetPosition,  List<Position>? renumberedNeighborPositions)  $default,) {final _that = this;
switch (_that) {
case _PositionPlacement():
return $default(_that.targetPosition,_that.renumberedNeighborPositions);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Position targetPosition,  List<Position>? renumberedNeighborPositions)?  $default,) {final _that = this;
switch (_that) {
case _PositionPlacement() when $default != null:
return $default(_that.targetPosition,_that.renumberedNeighborPositions);case _:
  return null;

}
}

}

/// @nodoc


class _PositionPlacement implements PositionPlacement {
  const _PositionPlacement({required this.targetPosition,  List<Position>? renumberedNeighborPositions}): _renumberedNeighborPositions = renumberedNeighborPositions;
  

@override final  Position targetPosition;
 final  List<Position>? _renumberedNeighborPositions;
@override List<Position>? get renumberedNeighborPositions {
  final value = _renumberedNeighborPositions;
  if (value == null) return null;
  if (_renumberedNeighborPositions is EqualUnmodifiableListView) return _renumberedNeighborPositions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}


/// Create a copy of PositionPlacement
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PositionPlacementCopyWith<_PositionPlacement> get copyWith => __$PositionPlacementCopyWithImpl<_PositionPlacement>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PositionPlacement&&(identical(other.targetPosition, targetPosition) || other.targetPosition == targetPosition)&&const DeepCollectionEquality().equals(other.renumberedNeighborPositions, _renumberedNeighborPositions));
}


@override
int get hashCode {
    return Object.hash(runtimeType,targetPosition,const DeepCollectionEquality().hash(_renumberedNeighborPositions));
}

@override
String toString() {
    return 'PositionPlacement(targetPosition: $targetPosition, renumberedNeighborPositions: $renumberedNeighborPositions)';
}


}

/// @nodoc
abstract mixin class _$PositionPlacementCopyWith<$Res> implements $PositionPlacementCopyWith<$Res> {
  factory _$PositionPlacementCopyWith(_PositionPlacement value, $Res Function(_PositionPlacement) _then) = __$PositionPlacementCopyWithImpl;
@override @useResult
$Res call({
 Position targetPosition, List<Position>? renumberedNeighborPositions
});




}
/// @nodoc
class __$PositionPlacementCopyWithImpl<$Res>
    implements _$PositionPlacementCopyWith<$Res> {
  __$PositionPlacementCopyWithImpl(this._self, this._then);

  final _PositionPlacement _self;
  final $Res Function(_PositionPlacement) _then;

/// Create a copy of PositionPlacement
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? targetPosition = null,Object? renumberedNeighborPositions = freezed,}) {
  return _then(_PositionPlacement(
targetPosition: null == targetPosition ? _self.targetPosition : targetPosition // ignore: cast_nullable_to_non_nullable
as Position,renumberedNeighborPositions: freezed == renumberedNeighborPositions ? _self._renumberedNeighborPositions : renumberedNeighborPositions // ignore: cast_nullable_to_non_nullable
as List<Position>?,
  ));
}


}

// dart format on
