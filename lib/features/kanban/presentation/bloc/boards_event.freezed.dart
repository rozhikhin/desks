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

 UniqueId get ownerId;
/// Create a copy of BoardsEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardsEventCopyWith<BoardsEvent> get copyWith => _$BoardsEventCopyWithImpl<BoardsEvent>(this as BoardsEvent, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BoardsEvent;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardsEvent&&(identical(other.ownerId, _this.ownerId) || other.ownerId == _this.ownerId));
}


@override
int get hashCode {
  final _this = this as BoardsEvent;
  return Object.hash(runtimeType,_this.ownerId);
}

@override
String toString() {
  final _this = this as BoardsEvent;
  return 'BoardsEvent(ownerId: ${_this.ownerId})';
}


}

/// @nodoc
abstract mixin class $BoardsEventCopyWith<$Res>  {
  factory $BoardsEventCopyWith(BoardsEvent value, $Res Function(BoardsEvent) _then) = _$BoardsEventCopyWithImpl;
@useResult
$Res call({
 UniqueId ownerId
});




}
/// @nodoc
class _$BoardsEventCopyWithImpl<$Res>
    implements $BoardsEventCopyWith<$Res> {
  _$BoardsEventCopyWithImpl(this._self, this._then);

  final BoardsEvent _self;
  final $Res Function(BoardsEvent) _then;

/// Create a copy of BoardsEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? ownerId = null,}) {
  return _then(BoardsEvent.started(
null == ownerId ? _self.ownerId : ownerId // ignore: cast_nullable_to_non_nullable
as UniqueId,
  ));
}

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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( BoardsStarted value)?  started,required TResult orElse(),}){
final _that = this;
switch (_that) {
case BoardsStarted() when started != null:
return started(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( BoardsStarted value)  started,}){
final _that = this;
switch (_that) {
case BoardsStarted():
return started(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( BoardsStarted value)?  started,}){
final _that = this;
switch (_that) {
case BoardsStarted() when started != null:
return started(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( UniqueId ownerId)?  started,required TResult orElse(),}) {final _that = this;
switch (_that) {
case BoardsStarted() when started != null:
return started(_that.ownerId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( UniqueId ownerId)  started,}) {final _that = this;
switch (_that) {
case BoardsStarted():
return started(_that.ownerId);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( UniqueId ownerId)?  started,}) {final _that = this;
switch (_that) {
case BoardsStarted() when started != null:
return started(_that.ownerId);case _:
  return null;

}
}

}

/// @nodoc


class BoardsStarted implements BoardsEvent {
  const BoardsStarted(this.ownerId);
  

@override final  UniqueId ownerId;

/// Create a copy of BoardsEvent
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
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
@override @useResult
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
@override @pragma('vm:prefer-inline') $Res call({Object? ownerId = null,}) {
  return _then(BoardsStarted(
null == ownerId ? _self.ownerId : ownerId // ignore: cast_nullable_to_non_nullable
as UniqueId,
  ));
}


}

// dart format on
