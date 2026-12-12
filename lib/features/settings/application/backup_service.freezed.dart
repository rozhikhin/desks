// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'backup_service.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BackupRunStatus {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BackupRunStatus);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BackupRunStatus()';
}


}

/// @nodoc
class $BackupRunStatusCopyWith<$Res>  {
$BackupRunStatusCopyWith(BackupRunStatus _, $Res Function(BackupRunStatus) __);
}


/// Adds pattern-matching-related methods to [BackupRunStatus].
extension BackupRunStatusPatterns on BackupRunStatus {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( BackupRunIdle value)?  idle,TResult Function( BackupRunRunning value)?  running,TResult Function( BackupRunSucceeded value)?  succeeded,TResult Function( BackupRunFailed value)?  failed,required TResult orElse(),}){
final _that = this;
switch (_that) {
case BackupRunIdle() when idle != null:
return idle(_that);case BackupRunRunning() when running != null:
return running(_that);case BackupRunSucceeded() when succeeded != null:
return succeeded(_that);case BackupRunFailed() when failed != null:
return failed(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( BackupRunIdle value)  idle,required TResult Function( BackupRunRunning value)  running,required TResult Function( BackupRunSucceeded value)  succeeded,required TResult Function( BackupRunFailed value)  failed,}){
final _that = this;
switch (_that) {
case BackupRunIdle():
return idle(_that);case BackupRunRunning():
return running(_that);case BackupRunSucceeded():
return succeeded(_that);case BackupRunFailed():
return failed(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( BackupRunIdle value)?  idle,TResult? Function( BackupRunRunning value)?  running,TResult? Function( BackupRunSucceeded value)?  succeeded,TResult? Function( BackupRunFailed value)?  failed,}){
final _that = this;
switch (_that) {
case BackupRunIdle() when idle != null:
return idle(_that);case BackupRunRunning() when running != null:
return running(_that);case BackupRunSucceeded() when succeeded != null:
return succeeded(_that);case BackupRunFailed() when failed != null:
return failed(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  idle,TResult Function( BackupTrigger trigger)?  running,TResult Function( BackupTrigger trigger,  BackupResult result)?  succeeded,TResult Function( BackupTrigger trigger,  BackupFailure failure)?  failed,required TResult orElse(),}) {final _that = this;
switch (_that) {
case BackupRunIdle() when idle != null:
return idle();case BackupRunRunning() when running != null:
return running(_that.trigger);case BackupRunSucceeded() when succeeded != null:
return succeeded(_that.trigger,_that.result);case BackupRunFailed() when failed != null:
return failed(_that.trigger,_that.failure);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  idle,required TResult Function( BackupTrigger trigger)  running,required TResult Function( BackupTrigger trigger,  BackupResult result)  succeeded,required TResult Function( BackupTrigger trigger,  BackupFailure failure)  failed,}) {final _that = this;
switch (_that) {
case BackupRunIdle():
return idle();case BackupRunRunning():
return running(_that.trigger);case BackupRunSucceeded():
return succeeded(_that.trigger,_that.result);case BackupRunFailed():
return failed(_that.trigger,_that.failure);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  idle,TResult? Function( BackupTrigger trigger)?  running,TResult? Function( BackupTrigger trigger,  BackupResult result)?  succeeded,TResult? Function( BackupTrigger trigger,  BackupFailure failure)?  failed,}) {final _that = this;
switch (_that) {
case BackupRunIdle() when idle != null:
return idle();case BackupRunRunning() when running != null:
return running(_that.trigger);case BackupRunSucceeded() when succeeded != null:
return succeeded(_that.trigger,_that.result);case BackupRunFailed() when failed != null:
return failed(_that.trigger,_that.failure);case _:
  return null;

}
}

}

/// @nodoc


class BackupRunIdle implements BackupRunStatus {
  const BackupRunIdle();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BackupRunIdle);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BackupRunStatus.idle()';
}


}




/// @nodoc


class BackupRunRunning implements BackupRunStatus {
  const BackupRunRunning({required this.trigger});
  

 final  BackupTrigger trigger;

/// Create a copy of BackupRunStatus
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BackupRunRunningCopyWith<BackupRunRunning> get copyWith => _$BackupRunRunningCopyWithImpl<BackupRunRunning>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BackupRunRunning&&(identical(other.trigger, trigger) || other.trigger == trigger));
}


@override
int get hashCode {
    return Object.hash(runtimeType,trigger);
}

@override
String toString() {
    return 'BackupRunStatus.running(trigger: $trigger)';
}


}

/// @nodoc
abstract mixin class $BackupRunRunningCopyWith<$Res> implements $BackupRunStatusCopyWith<$Res> {
  factory $BackupRunRunningCopyWith(BackupRunRunning value, $Res Function(BackupRunRunning) _then) = _$BackupRunRunningCopyWithImpl;
@useResult
$Res call({
 BackupTrigger trigger
});




}
/// @nodoc
class _$BackupRunRunningCopyWithImpl<$Res>
    implements $BackupRunRunningCopyWith<$Res> {
  _$BackupRunRunningCopyWithImpl(this._self, this._then);

  final BackupRunRunning _self;
  final $Res Function(BackupRunRunning) _then;

/// Create a copy of BackupRunStatus
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? trigger = null,}) {
  return _then(BackupRunRunning(
trigger: null == trigger ? _self.trigger : trigger // ignore: cast_nullable_to_non_nullable
as BackupTrigger,
  ));
}


}

/// @nodoc


class BackupRunSucceeded implements BackupRunStatus {
  const BackupRunSucceeded({required this.trigger, required this.result});
  

 final  BackupTrigger trigger;
 final  BackupResult result;

/// Create a copy of BackupRunStatus
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BackupRunSucceededCopyWith<BackupRunSucceeded> get copyWith => _$BackupRunSucceededCopyWithImpl<BackupRunSucceeded>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BackupRunSucceeded&&(identical(other.trigger, trigger) || other.trigger == trigger)&&(identical(other.result, result) || other.result == result));
}


@override
int get hashCode {
    return Object.hash(runtimeType,trigger,result);
}

@override
String toString() {
    return 'BackupRunStatus.succeeded(trigger: $trigger, result: $result)';
}


}

/// @nodoc
abstract mixin class $BackupRunSucceededCopyWith<$Res> implements $BackupRunStatusCopyWith<$Res> {
  factory $BackupRunSucceededCopyWith(BackupRunSucceeded value, $Res Function(BackupRunSucceeded) _then) = _$BackupRunSucceededCopyWithImpl;
@useResult
$Res call({
 BackupTrigger trigger, BackupResult result
});


$BackupResultCopyWith<$Res> get result;

}
/// @nodoc
class _$BackupRunSucceededCopyWithImpl<$Res>
    implements $BackupRunSucceededCopyWith<$Res> {
  _$BackupRunSucceededCopyWithImpl(this._self, this._then);

  final BackupRunSucceeded _self;
  final $Res Function(BackupRunSucceeded) _then;

/// Create a copy of BackupRunStatus
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? trigger = null,Object? result = null,}) {
  return _then(BackupRunSucceeded(
trigger: null == trigger ? _self.trigger : trigger // ignore: cast_nullable_to_non_nullable
as BackupTrigger,result: null == result ? _self.result : result // ignore: cast_nullable_to_non_nullable
as BackupResult,
  ));
}

/// Create a copy of BackupRunStatus
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BackupResultCopyWith<$Res> get result {
  
  return $BackupResultCopyWith<$Res>(_self.result, (value) {
    return _then(_self.copyWith(result: value));
  });
}
}

/// @nodoc


class BackupRunFailed implements BackupRunStatus {
  const BackupRunFailed({required this.trigger, required this.failure});
  

 final  BackupTrigger trigger;
 final  BackupFailure failure;

/// Create a copy of BackupRunStatus
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BackupRunFailedCopyWith<BackupRunFailed> get copyWith => _$BackupRunFailedCopyWithImpl<BackupRunFailed>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BackupRunFailed&&(identical(other.trigger, trigger) || other.trigger == trigger)&&(identical(other.failure, failure) || other.failure == failure));
}


@override
int get hashCode {
    return Object.hash(runtimeType,trigger,failure);
}

@override
String toString() {
    return 'BackupRunStatus.failed(trigger: $trigger, failure: $failure)';
}


}

/// @nodoc
abstract mixin class $BackupRunFailedCopyWith<$Res> implements $BackupRunStatusCopyWith<$Res> {
  factory $BackupRunFailedCopyWith(BackupRunFailed value, $Res Function(BackupRunFailed) _then) = _$BackupRunFailedCopyWithImpl;
@useResult
$Res call({
 BackupTrigger trigger, BackupFailure failure
});


$BackupFailureCopyWith<$Res> get failure;

}
/// @nodoc
class _$BackupRunFailedCopyWithImpl<$Res>
    implements $BackupRunFailedCopyWith<$Res> {
  _$BackupRunFailedCopyWithImpl(this._self, this._then);

  final BackupRunFailed _self;
  final $Res Function(BackupRunFailed) _then;

/// Create a copy of BackupRunStatus
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? trigger = null,Object? failure = null,}) {
  return _then(BackupRunFailed(
trigger: null == trigger ? _self.trigger : trigger // ignore: cast_nullable_to_non_nullable
as BackupTrigger,failure: null == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as BackupFailure,
  ));
}

/// Create a copy of BackupRunStatus
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BackupFailureCopyWith<$Res> get failure {
  
  return $BackupFailureCopyWith<$Res>(_self.failure, (value) {
    return _then(_self.copyWith(failure: value));
  });
}
}

// dart format on
