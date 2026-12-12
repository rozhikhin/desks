// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'dialog_action_cubit.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$DialogActionState {

 bool get isSubmitting; KanbanFailure? get failure;
/// Create a copy of DialogActionState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DialogActionStateCopyWith<DialogActionState> get copyWith => _$DialogActionStateCopyWithImpl<DialogActionState>(this as DialogActionState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as DialogActionState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DialogActionState&&(identical(other.isSubmitting, _this.isSubmitting) || other.isSubmitting == _this.isSubmitting)&&(identical(other.failure, _this.failure) || other.failure == _this.failure));
}


@override
int get hashCode {
  final _this = this as DialogActionState;
  return Object.hash(runtimeType,_this.isSubmitting,_this.failure);
}

@override
String toString() {
  final _this = this as DialogActionState;
  return 'DialogActionState(isSubmitting: ${_this.isSubmitting}, failure: ${_this.failure})';
}


}

/// @nodoc
abstract mixin class $DialogActionStateCopyWith<$Res>  {
  factory $DialogActionStateCopyWith(DialogActionState value, $Res Function(DialogActionState) _then) = _$DialogActionStateCopyWithImpl;
@useResult
$Res call({
 bool isSubmitting, KanbanFailure? failure
});


$KanbanFailureCopyWith<$Res>? get failure;

}
/// @nodoc
class _$DialogActionStateCopyWithImpl<$Res>
    implements $DialogActionStateCopyWith<$Res> {
  _$DialogActionStateCopyWithImpl(this._self, this._then);

  final DialogActionState _self;
  final $Res Function(DialogActionState) _then;

/// Create a copy of DialogActionState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isSubmitting = null,Object? failure = freezed,}) {
  return _then(DialogActionState(
isSubmitting: null == isSubmitting ? _self.isSubmitting : isSubmitting // ignore: cast_nullable_to_non_nullable
as bool,failure: freezed == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as KanbanFailure?,
  ));
}
/// Create a copy of DialogActionState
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


/// Adds pattern-matching-related methods to [DialogActionState].
extension DialogActionStatePatterns on DialogActionState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DialogActionState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DialogActionState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DialogActionState value)  $default,){
final _that = this;
switch (_that) {
case _DialogActionState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DialogActionState value)?  $default,){
final _that = this;
switch (_that) {
case _DialogActionState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool isSubmitting,  KanbanFailure? failure)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DialogActionState() when $default != null:
return $default(_that.isSubmitting,_that.failure);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool isSubmitting,  KanbanFailure? failure)  $default,) {final _that = this;
switch (_that) {
case _DialogActionState():
return $default(_that.isSubmitting,_that.failure);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool isSubmitting,  KanbanFailure? failure)?  $default,) {final _that = this;
switch (_that) {
case _DialogActionState() when $default != null:
return $default(_that.isSubmitting,_that.failure);case _:
  return null;

}
}

}

/// @nodoc


class _DialogActionState implements DialogActionState {
  const _DialogActionState({this.isSubmitting = false, this.failure});
  

@override@JsonKey() final  bool isSubmitting;
@override final  KanbanFailure? failure;

/// Create a copy of DialogActionState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DialogActionStateCopyWith<_DialogActionState> get copyWith => __$DialogActionStateCopyWithImpl<_DialogActionState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DialogActionState&&(identical(other.isSubmitting, isSubmitting) || other.isSubmitting == isSubmitting)&&(identical(other.failure, failure) || other.failure == failure));
}


@override
int get hashCode {
    return Object.hash(runtimeType,isSubmitting,failure);
}

@override
String toString() {
    return 'DialogActionState(isSubmitting: $isSubmitting, failure: $failure)';
}


}

/// @nodoc
abstract mixin class _$DialogActionStateCopyWith<$Res> implements $DialogActionStateCopyWith<$Res> {
  factory _$DialogActionStateCopyWith(_DialogActionState value, $Res Function(_DialogActionState) _then) = __$DialogActionStateCopyWithImpl;
@override @useResult
$Res call({
 bool isSubmitting, KanbanFailure? failure
});


@override $KanbanFailureCopyWith<$Res>? get failure;

}
/// @nodoc
class __$DialogActionStateCopyWithImpl<$Res>
    implements _$DialogActionStateCopyWith<$Res> {
  __$DialogActionStateCopyWithImpl(this._self, this._then);

  final _DialogActionState _self;
  final $Res Function(_DialogActionState) _then;

/// Create a copy of DialogActionState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isSubmitting = null,Object? failure = freezed,}) {
  return _then(_DialogActionState(
isSubmitting: null == isSubmitting ? _self.isSubmitting : isSubmitting // ignore: cast_nullable_to_non_nullable
as bool,failure: freezed == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as KanbanFailure?,
  ));
}

/// Create a copy of DialogActionState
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
