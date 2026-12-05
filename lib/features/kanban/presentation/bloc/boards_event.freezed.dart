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





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardsEvent);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BoardsEvent()';
}


}

/// @nodoc
class $BoardsEventCopyWith<$Res>  {
$BoardsEventCopyWith(BoardsEvent _, $Res Function(BoardsEvent) __);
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( BoardsStarted value)?  started,TResult Function( BoardsCreateBoardRequested value)?  createBoardRequested,TResult Function( BoardsSubmitFailureCleared value)?  submitFailureCleared,required TResult orElse(),}){
final _that = this;
switch (_that) {
case BoardsStarted() when started != null:
return started(_that);case BoardsCreateBoardRequested() when createBoardRequested != null:
return createBoardRequested(_that);case BoardsSubmitFailureCleared() when submitFailureCleared != null:
return submitFailureCleared(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( BoardsStarted value)  started,required TResult Function( BoardsCreateBoardRequested value)  createBoardRequested,required TResult Function( BoardsSubmitFailureCleared value)  submitFailureCleared,}){
final _that = this;
switch (_that) {
case BoardsStarted():
return started(_that);case BoardsCreateBoardRequested():
return createBoardRequested(_that);case BoardsSubmitFailureCleared():
return submitFailureCleared(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( BoardsStarted value)?  started,TResult? Function( BoardsCreateBoardRequested value)?  createBoardRequested,TResult? Function( BoardsSubmitFailureCleared value)?  submitFailureCleared,}){
final _that = this;
switch (_that) {
case BoardsStarted() when started != null:
return started(_that);case BoardsCreateBoardRequested() when createBoardRequested != null:
return createBoardRequested(_that);case BoardsSubmitFailureCleared() when submitFailureCleared != null:
return submitFailureCleared(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( UniqueId ownerId)?  started,TResult Function( String title,  String colorHex)?  createBoardRequested,TResult Function()?  submitFailureCleared,required TResult orElse(),}) {final _that = this;
switch (_that) {
case BoardsStarted() when started != null:
return started(_that.ownerId);case BoardsCreateBoardRequested() when createBoardRequested != null:
return createBoardRequested(_that.title,_that.colorHex);case BoardsSubmitFailureCleared() when submitFailureCleared != null:
return submitFailureCleared();case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( UniqueId ownerId)  started,required TResult Function( String title,  String colorHex)  createBoardRequested,required TResult Function()  submitFailureCleared,}) {final _that = this;
switch (_that) {
case BoardsStarted():
return started(_that.ownerId);case BoardsCreateBoardRequested():
return createBoardRequested(_that.title,_that.colorHex);case BoardsSubmitFailureCleared():
return submitFailureCleared();}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( UniqueId ownerId)?  started,TResult? Function( String title,  String colorHex)?  createBoardRequested,TResult? Function()?  submitFailureCleared,}) {final _that = this;
switch (_that) {
case BoardsStarted() when started != null:
return started(_that.ownerId);case BoardsCreateBoardRequested() when createBoardRequested != null:
return createBoardRequested(_that.title,_that.colorHex);case BoardsSubmitFailureCleared() when submitFailureCleared != null:
return submitFailureCleared();case _:
  return null;

}
}

}

/// @nodoc


class BoardsStarted implements BoardsEvent {
  const BoardsStarted(this.ownerId);
  

 final  UniqueId ownerId;

/// Create a copy of BoardsEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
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
@useResult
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
@pragma('vm:prefer-inline') $Res call({Object? ownerId = null,}) {
  return _then(BoardsStarted(
null == ownerId ? _self.ownerId : ownerId // ignore: cast_nullable_to_non_nullable
as UniqueId,
  ));
}


}

/// @nodoc


class BoardsCreateBoardRequested implements BoardsEvent {
  const BoardsCreateBoardRequested({required this.title, required this.colorHex});
  

 final  String title;
 final  String colorHex;

/// Create a copy of BoardsEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardsCreateBoardRequestedCopyWith<BoardsCreateBoardRequested> get copyWith => _$BoardsCreateBoardRequestedCopyWithImpl<BoardsCreateBoardRequested>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardsCreateBoardRequested&&(identical(other.title, title) || other.title == title)&&(identical(other.colorHex, colorHex) || other.colorHex == colorHex));
}


@override
int get hashCode {
    return Object.hash(runtimeType,title,colorHex);
}

@override
String toString() {
    return 'BoardsEvent.createBoardRequested(title: $title, colorHex: $colorHex)';
}


}

/// @nodoc
abstract mixin class $BoardsCreateBoardRequestedCopyWith<$Res> implements $BoardsEventCopyWith<$Res> {
  factory $BoardsCreateBoardRequestedCopyWith(BoardsCreateBoardRequested value, $Res Function(BoardsCreateBoardRequested) _then) = _$BoardsCreateBoardRequestedCopyWithImpl;
@useResult
$Res call({
 String title, String colorHex
});




}
/// @nodoc
class _$BoardsCreateBoardRequestedCopyWithImpl<$Res>
    implements $BoardsCreateBoardRequestedCopyWith<$Res> {
  _$BoardsCreateBoardRequestedCopyWithImpl(this._self, this._then);

  final BoardsCreateBoardRequested _self;
  final $Res Function(BoardsCreateBoardRequested) _then;

/// Create a copy of BoardsEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? title = null,Object? colorHex = null,}) {
  return _then(BoardsCreateBoardRequested(
title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,colorHex: null == colorHex ? _self.colorHex : colorHex // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class BoardsSubmitFailureCleared implements BoardsEvent {
  const BoardsSubmitFailureCleared();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardsSubmitFailureCleared);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BoardsEvent.submitFailureCleared()';
}


}




// dart format on
