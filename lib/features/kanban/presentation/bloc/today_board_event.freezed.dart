// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'today_board_event.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TodayBoardEvent {

 UniqueId get ownerId;
/// Create a copy of TodayBoardEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TodayBoardEventCopyWith<TodayBoardEvent> get copyWith => _$TodayBoardEventCopyWithImpl<TodayBoardEvent>(this as TodayBoardEvent, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TodayBoardEvent;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TodayBoardEvent&&(identical(other.ownerId, _this.ownerId) || other.ownerId == _this.ownerId));
}


@override
int get hashCode {
  final _this = this as TodayBoardEvent;
  return Object.hash(runtimeType,_this.ownerId);
}

@override
String toString() {
  final _this = this as TodayBoardEvent;
  return 'TodayBoardEvent(ownerId: ${_this.ownerId})';
}


}

/// @nodoc
abstract mixin class $TodayBoardEventCopyWith<$Res>  {
  factory $TodayBoardEventCopyWith(TodayBoardEvent value, $Res Function(TodayBoardEvent) _then) = _$TodayBoardEventCopyWithImpl;
@useResult
$Res call({
 UniqueId ownerId
});




}
/// @nodoc
class _$TodayBoardEventCopyWithImpl<$Res>
    implements $TodayBoardEventCopyWith<$Res> {
  _$TodayBoardEventCopyWithImpl(this._self, this._then);

  final TodayBoardEvent _self;
  final $Res Function(TodayBoardEvent) _then;

/// Create a copy of TodayBoardEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? ownerId = null,}) {
  return _then(TodayBoardEvent.started(
null == ownerId ? _self.ownerId : ownerId // ignore: cast_nullable_to_non_nullable
as UniqueId,
  ));
}

}


/// Adds pattern-matching-related methods to [TodayBoardEvent].
extension TodayBoardEventPatterns on TodayBoardEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( TodayBoardStarted value)?  started,required TResult orElse(),}){
final _that = this;
switch (_that) {
case TodayBoardStarted() when started != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( TodayBoardStarted value)  started,}){
final _that = this;
switch (_that) {
case TodayBoardStarted():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( TodayBoardStarted value)?  started,}){
final _that = this;
switch (_that) {
case TodayBoardStarted() when started != null:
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
case TodayBoardStarted() when started != null:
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
case TodayBoardStarted():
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
case TodayBoardStarted() when started != null:
return started(_that.ownerId);case _:
  return null;

}
}

}

/// @nodoc


class TodayBoardStarted implements TodayBoardEvent {
  const TodayBoardStarted(this.ownerId);
  

@override final  UniqueId ownerId;

/// Create a copy of TodayBoardEvent
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TodayBoardStartedCopyWith<TodayBoardStarted> get copyWith => _$TodayBoardStartedCopyWithImpl<TodayBoardStarted>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is TodayBoardStarted&&(identical(other.ownerId, ownerId) || other.ownerId == ownerId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,ownerId);
}

@override
String toString() {
    return 'TodayBoardEvent.started(ownerId: $ownerId)';
}


}

/// @nodoc
abstract mixin class $TodayBoardStartedCopyWith<$Res> implements $TodayBoardEventCopyWith<$Res> {
  factory $TodayBoardStartedCopyWith(TodayBoardStarted value, $Res Function(TodayBoardStarted) _then) = _$TodayBoardStartedCopyWithImpl;
@override @useResult
$Res call({
 UniqueId ownerId
});




}
/// @nodoc
class _$TodayBoardStartedCopyWithImpl<$Res>
    implements $TodayBoardStartedCopyWith<$Res> {
  _$TodayBoardStartedCopyWithImpl(this._self, this._then);

  final TodayBoardStarted _self;
  final $Res Function(TodayBoardStarted) _then;

/// Create a copy of TodayBoardEvent
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? ownerId = null,}) {
  return _then(TodayBoardStarted(
null == ownerId ? _self.ownerId : ownerId // ignore: cast_nullable_to_non_nullable
as UniqueId,
  ));
}


}

// dart format on
