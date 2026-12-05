// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'value_failure.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ValueFailure {

 Object get failedValue;



@override
bool operator ==(Object other) {
  final _this = this as ValueFailure;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ValueFailure&&const DeepCollectionEquality().equals(other.failedValue, _this.failedValue));
}


@override
int get hashCode {
  final _this = this as ValueFailure;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.failedValue));
}

@override
String toString() {
  final _this = this as ValueFailure;
  return 'ValueFailure(failedValue: ${_this.failedValue})';
}


}

/// @nodoc
class $ValueFailureCopyWith<$Res>  {
$ValueFailureCopyWith(ValueFailure _, $Res Function(ValueFailure) __);
}


/// Adds pattern-matching-related methods to [ValueFailure].
extension ValueFailurePatterns on ValueFailure {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( InvalidUniqueId value)?  invalidUniqueId,TResult Function( EmptyValue value)?  empty,TResult Function( TooShort value)?  tooShort,TResult Function( ExceedingLength value)?  exceedingLength,TResult Function( InvalidFormat value)?  invalidFormat,TResult Function( InvalidValue value)?  invalidValue,required TResult orElse(),}){
final _that = this;
switch (_that) {
case InvalidUniqueId() when invalidUniqueId != null:
return invalidUniqueId(_that);case EmptyValue() when empty != null:
return empty(_that);case TooShort() when tooShort != null:
return tooShort(_that);case ExceedingLength() when exceedingLength != null:
return exceedingLength(_that);case InvalidFormat() when invalidFormat != null:
return invalidFormat(_that);case InvalidValue() when invalidValue != null:
return invalidValue(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( InvalidUniqueId value)  invalidUniqueId,required TResult Function( EmptyValue value)  empty,required TResult Function( TooShort value)  tooShort,required TResult Function( ExceedingLength value)  exceedingLength,required TResult Function( InvalidFormat value)  invalidFormat,required TResult Function( InvalidValue value)  invalidValue,}){
final _that = this;
switch (_that) {
case InvalidUniqueId():
return invalidUniqueId(_that);case EmptyValue():
return empty(_that);case TooShort():
return tooShort(_that);case ExceedingLength():
return exceedingLength(_that);case InvalidFormat():
return invalidFormat(_that);case InvalidValue():
return invalidValue(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( InvalidUniqueId value)?  invalidUniqueId,TResult? Function( EmptyValue value)?  empty,TResult? Function( TooShort value)?  tooShort,TResult? Function( ExceedingLength value)?  exceedingLength,TResult? Function( InvalidFormat value)?  invalidFormat,TResult? Function( InvalidValue value)?  invalidValue,}){
final _that = this;
switch (_that) {
case InvalidUniqueId() when invalidUniqueId != null:
return invalidUniqueId(_that);case EmptyValue() when empty != null:
return empty(_that);case TooShort() when tooShort != null:
return tooShort(_that);case ExceedingLength() when exceedingLength != null:
return exceedingLength(_that);case InvalidFormat() when invalidFormat != null:
return invalidFormat(_that);case InvalidValue() when invalidValue != null:
return invalidValue(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( String failedValue)?  invalidUniqueId,TResult Function( String failedValue)?  empty,TResult Function( String failedValue,  int minLength)?  tooShort,TResult Function( String failedValue,  int maxLength)?  exceedingLength,TResult Function( String failedValue)?  invalidFormat,TResult Function( Object failedValue)?  invalidValue,required TResult orElse(),}) {final _that = this;
switch (_that) {
case InvalidUniqueId() when invalidUniqueId != null:
return invalidUniqueId(_that.failedValue);case EmptyValue() when empty != null:
return empty(_that.failedValue);case TooShort() when tooShort != null:
return tooShort(_that.failedValue,_that.minLength);case ExceedingLength() when exceedingLength != null:
return exceedingLength(_that.failedValue,_that.maxLength);case InvalidFormat() when invalidFormat != null:
return invalidFormat(_that.failedValue);case InvalidValue() when invalidValue != null:
return invalidValue(_that.failedValue);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( String failedValue)  invalidUniqueId,required TResult Function( String failedValue)  empty,required TResult Function( String failedValue,  int minLength)  tooShort,required TResult Function( String failedValue,  int maxLength)  exceedingLength,required TResult Function( String failedValue)  invalidFormat,required TResult Function( Object failedValue)  invalidValue,}) {final _that = this;
switch (_that) {
case InvalidUniqueId():
return invalidUniqueId(_that.failedValue);case EmptyValue():
return empty(_that.failedValue);case TooShort():
return tooShort(_that.failedValue,_that.minLength);case ExceedingLength():
return exceedingLength(_that.failedValue,_that.maxLength);case InvalidFormat():
return invalidFormat(_that.failedValue);case InvalidValue():
return invalidValue(_that.failedValue);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( String failedValue)?  invalidUniqueId,TResult? Function( String failedValue)?  empty,TResult? Function( String failedValue,  int minLength)?  tooShort,TResult? Function( String failedValue,  int maxLength)?  exceedingLength,TResult? Function( String failedValue)?  invalidFormat,TResult? Function( Object failedValue)?  invalidValue,}) {final _that = this;
switch (_that) {
case InvalidUniqueId() when invalidUniqueId != null:
return invalidUniqueId(_that.failedValue);case EmptyValue() when empty != null:
return empty(_that.failedValue);case TooShort() when tooShort != null:
return tooShort(_that.failedValue,_that.minLength);case ExceedingLength() when exceedingLength != null:
return exceedingLength(_that.failedValue,_that.maxLength);case InvalidFormat() when invalidFormat != null:
return invalidFormat(_that.failedValue);case InvalidValue() when invalidValue != null:
return invalidValue(_that.failedValue);case _:
  return null;

}
}

}

/// @nodoc


class InvalidUniqueId implements ValueFailure {
  const InvalidUniqueId({required this.failedValue});
  

@override final  String failedValue;

/// Create a copy of ValueFailure
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InvalidUniqueIdCopyWith<InvalidUniqueId> get copyWith => _$InvalidUniqueIdCopyWithImpl<InvalidUniqueId>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InvalidUniqueId&&(identical(other.failedValue, failedValue) || other.failedValue == failedValue));
}


@override
int get hashCode {
    return Object.hash(runtimeType,failedValue);
}

@override
String toString() {
    return 'ValueFailure.invalidUniqueId(failedValue: $failedValue)';
}


}

/// @nodoc
abstract mixin class $InvalidUniqueIdCopyWith<$Res> implements $ValueFailureCopyWith<$Res> {
  factory $InvalidUniqueIdCopyWith(InvalidUniqueId value, $Res Function(InvalidUniqueId) _then) = _$InvalidUniqueIdCopyWithImpl;
@useResult
$Res call({
 String failedValue
});




}
/// @nodoc
class _$InvalidUniqueIdCopyWithImpl<$Res>
    implements $InvalidUniqueIdCopyWith<$Res> {
  _$InvalidUniqueIdCopyWithImpl(this._self, this._then);

  final InvalidUniqueId _self;
  final $Res Function(InvalidUniqueId) _then;

/// Create a copy of ValueFailure
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? failedValue = null,}) {
  return _then(InvalidUniqueId(
failedValue: null == failedValue ? _self.failedValue : failedValue // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class EmptyValue implements ValueFailure {
  const EmptyValue({required this.failedValue});
  

@override final  String failedValue;

/// Create a copy of ValueFailure
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EmptyValueCopyWith<EmptyValue> get copyWith => _$EmptyValueCopyWithImpl<EmptyValue>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is EmptyValue&&(identical(other.failedValue, failedValue) || other.failedValue == failedValue));
}


@override
int get hashCode {
    return Object.hash(runtimeType,failedValue);
}

@override
String toString() {
    return 'ValueFailure.empty(failedValue: $failedValue)';
}


}

/// @nodoc
abstract mixin class $EmptyValueCopyWith<$Res> implements $ValueFailureCopyWith<$Res> {
  factory $EmptyValueCopyWith(EmptyValue value, $Res Function(EmptyValue) _then) = _$EmptyValueCopyWithImpl;
@useResult
$Res call({
 String failedValue
});




}
/// @nodoc
class _$EmptyValueCopyWithImpl<$Res>
    implements $EmptyValueCopyWith<$Res> {
  _$EmptyValueCopyWithImpl(this._self, this._then);

  final EmptyValue _self;
  final $Res Function(EmptyValue) _then;

/// Create a copy of ValueFailure
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? failedValue = null,}) {
  return _then(EmptyValue(
failedValue: null == failedValue ? _self.failedValue : failedValue // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class TooShort implements ValueFailure {
  const TooShort({required this.failedValue, required this.minLength});
  

@override final  String failedValue;
 final  int minLength;

/// Create a copy of ValueFailure
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TooShortCopyWith<TooShort> get copyWith => _$TooShortCopyWithImpl<TooShort>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is TooShort&&(identical(other.failedValue, failedValue) || other.failedValue == failedValue)&&(identical(other.minLength, minLength) || other.minLength == minLength));
}


@override
int get hashCode {
    return Object.hash(runtimeType,failedValue,minLength);
}

@override
String toString() {
    return 'ValueFailure.tooShort(failedValue: $failedValue, minLength: $minLength)';
}


}

/// @nodoc
abstract mixin class $TooShortCopyWith<$Res> implements $ValueFailureCopyWith<$Res> {
  factory $TooShortCopyWith(TooShort value, $Res Function(TooShort) _then) = _$TooShortCopyWithImpl;
@useResult
$Res call({
 String failedValue, int minLength
});




}
/// @nodoc
class _$TooShortCopyWithImpl<$Res>
    implements $TooShortCopyWith<$Res> {
  _$TooShortCopyWithImpl(this._self, this._then);

  final TooShort _self;
  final $Res Function(TooShort) _then;

/// Create a copy of ValueFailure
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? failedValue = null,Object? minLength = null,}) {
  return _then(TooShort(
failedValue: null == failedValue ? _self.failedValue : failedValue // ignore: cast_nullable_to_non_nullable
as String,minLength: null == minLength ? _self.minLength : minLength // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc


class ExceedingLength implements ValueFailure {
  const ExceedingLength({required this.failedValue, required this.maxLength});
  

@override final  String failedValue;
 final  int maxLength;

/// Create a copy of ValueFailure
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ExceedingLengthCopyWith<ExceedingLength> get copyWith => _$ExceedingLengthCopyWithImpl<ExceedingLength>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ExceedingLength&&(identical(other.failedValue, failedValue) || other.failedValue == failedValue)&&(identical(other.maxLength, maxLength) || other.maxLength == maxLength));
}


@override
int get hashCode {
    return Object.hash(runtimeType,failedValue,maxLength);
}

@override
String toString() {
    return 'ValueFailure.exceedingLength(failedValue: $failedValue, maxLength: $maxLength)';
}


}

/// @nodoc
abstract mixin class $ExceedingLengthCopyWith<$Res> implements $ValueFailureCopyWith<$Res> {
  factory $ExceedingLengthCopyWith(ExceedingLength value, $Res Function(ExceedingLength) _then) = _$ExceedingLengthCopyWithImpl;
@useResult
$Res call({
 String failedValue, int maxLength
});




}
/// @nodoc
class _$ExceedingLengthCopyWithImpl<$Res>
    implements $ExceedingLengthCopyWith<$Res> {
  _$ExceedingLengthCopyWithImpl(this._self, this._then);

  final ExceedingLength _self;
  final $Res Function(ExceedingLength) _then;

/// Create a copy of ValueFailure
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? failedValue = null,Object? maxLength = null,}) {
  return _then(ExceedingLength(
failedValue: null == failedValue ? _self.failedValue : failedValue // ignore: cast_nullable_to_non_nullable
as String,maxLength: null == maxLength ? _self.maxLength : maxLength // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc


class InvalidFormat implements ValueFailure {
  const InvalidFormat({required this.failedValue});
  

@override final  String failedValue;

/// Create a copy of ValueFailure
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InvalidFormatCopyWith<InvalidFormat> get copyWith => _$InvalidFormatCopyWithImpl<InvalidFormat>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InvalidFormat&&(identical(other.failedValue, failedValue) || other.failedValue == failedValue));
}


@override
int get hashCode {
    return Object.hash(runtimeType,failedValue);
}

@override
String toString() {
    return 'ValueFailure.invalidFormat(failedValue: $failedValue)';
}


}

/// @nodoc
abstract mixin class $InvalidFormatCopyWith<$Res> implements $ValueFailureCopyWith<$Res> {
  factory $InvalidFormatCopyWith(InvalidFormat value, $Res Function(InvalidFormat) _then) = _$InvalidFormatCopyWithImpl;
@useResult
$Res call({
 String failedValue
});




}
/// @nodoc
class _$InvalidFormatCopyWithImpl<$Res>
    implements $InvalidFormatCopyWith<$Res> {
  _$InvalidFormatCopyWithImpl(this._self, this._then);

  final InvalidFormat _self;
  final $Res Function(InvalidFormat) _then;

/// Create a copy of ValueFailure
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? failedValue = null,}) {
  return _then(InvalidFormat(
failedValue: null == failedValue ? _self.failedValue : failedValue // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class InvalidValue implements ValueFailure {
  const InvalidValue({required this.failedValue});
  

@override final  Object failedValue;

/// Create a copy of ValueFailure
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InvalidValueCopyWith<InvalidValue> get copyWith => _$InvalidValueCopyWithImpl<InvalidValue>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InvalidValue&&const DeepCollectionEquality().equals(other.failedValue, failedValue));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(failedValue));
}

@override
String toString() {
    return 'ValueFailure.invalidValue(failedValue: $failedValue)';
}


}

/// @nodoc
abstract mixin class $InvalidValueCopyWith<$Res> implements $ValueFailureCopyWith<$Res> {
  factory $InvalidValueCopyWith(InvalidValue value, $Res Function(InvalidValue) _then) = _$InvalidValueCopyWithImpl;
@useResult
$Res call({
 Object failedValue
});




}
/// @nodoc
class _$InvalidValueCopyWithImpl<$Res>
    implements $InvalidValueCopyWith<$Res> {
  _$InvalidValueCopyWithImpl(this._self, this._then);

  final InvalidValue _self;
  final $Res Function(InvalidValue) _then;

/// Create a copy of ValueFailure
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? failedValue = null,}) {
  return _then(InvalidValue(
failedValue: null == failedValue ? _self.failedValue : failedValue ,
  ));
}


}

// dart format on
