// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'auth_failure.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AuthFailure {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AuthFailure);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AuthFailure()';
}


}

/// @nodoc
class $AuthFailureCopyWith<$Res>  {
$AuthFailureCopyWith(AuthFailure _, $Res Function(AuthFailure) __);
}


/// Adds pattern-matching-related methods to [AuthFailure].
extension AuthFailurePatterns on AuthFailure {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( InvalidEmail value)?  invalidEmail,TResult Function( InvalidPassword value)?  invalidPassword,TResult Function( PasswordMismatch value)?  passwordMismatch,TResult Function( EmailAlreadyInUse value)?  emailAlreadyInUse,TResult Function( InvalidCredentials value)?  invalidCredentials,TResult Function( RegistrationSessionFailure value)?  registrationSessionFailure,TResult Function( StorageFailure value)?  storageFailure,TResult Function( StorageReadFailure value)?  storageReadFailure,TResult Function( DatabaseFailure value)?  databaseFailure,required TResult orElse(),}){
final _that = this;
switch (_that) {
case InvalidEmail() when invalidEmail != null:
return invalidEmail(_that);case InvalidPassword() when invalidPassword != null:
return invalidPassword(_that);case PasswordMismatch() when passwordMismatch != null:
return passwordMismatch(_that);case EmailAlreadyInUse() when emailAlreadyInUse != null:
return emailAlreadyInUse(_that);case InvalidCredentials() when invalidCredentials != null:
return invalidCredentials(_that);case RegistrationSessionFailure() when registrationSessionFailure != null:
return registrationSessionFailure(_that);case StorageFailure() when storageFailure != null:
return storageFailure(_that);case StorageReadFailure() when storageReadFailure != null:
return storageReadFailure(_that);case DatabaseFailure() when databaseFailure != null:
return databaseFailure(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( InvalidEmail value)  invalidEmail,required TResult Function( InvalidPassword value)  invalidPassword,required TResult Function( PasswordMismatch value)  passwordMismatch,required TResult Function( EmailAlreadyInUse value)  emailAlreadyInUse,required TResult Function( InvalidCredentials value)  invalidCredentials,required TResult Function( RegistrationSessionFailure value)  registrationSessionFailure,required TResult Function( StorageFailure value)  storageFailure,required TResult Function( StorageReadFailure value)  storageReadFailure,required TResult Function( DatabaseFailure value)  databaseFailure,}){
final _that = this;
switch (_that) {
case InvalidEmail():
return invalidEmail(_that);case InvalidPassword():
return invalidPassword(_that);case PasswordMismatch():
return passwordMismatch(_that);case EmailAlreadyInUse():
return emailAlreadyInUse(_that);case InvalidCredentials():
return invalidCredentials(_that);case RegistrationSessionFailure():
return registrationSessionFailure(_that);case StorageFailure():
return storageFailure(_that);case StorageReadFailure():
return storageReadFailure(_that);case DatabaseFailure():
return databaseFailure(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( InvalidEmail value)?  invalidEmail,TResult? Function( InvalidPassword value)?  invalidPassword,TResult? Function( PasswordMismatch value)?  passwordMismatch,TResult? Function( EmailAlreadyInUse value)?  emailAlreadyInUse,TResult? Function( InvalidCredentials value)?  invalidCredentials,TResult? Function( RegistrationSessionFailure value)?  registrationSessionFailure,TResult? Function( StorageFailure value)?  storageFailure,TResult? Function( StorageReadFailure value)?  storageReadFailure,TResult? Function( DatabaseFailure value)?  databaseFailure,}){
final _that = this;
switch (_that) {
case InvalidEmail() when invalidEmail != null:
return invalidEmail(_that);case InvalidPassword() when invalidPassword != null:
return invalidPassword(_that);case PasswordMismatch() when passwordMismatch != null:
return passwordMismatch(_that);case EmailAlreadyInUse() when emailAlreadyInUse != null:
return emailAlreadyInUse(_that);case InvalidCredentials() when invalidCredentials != null:
return invalidCredentials(_that);case RegistrationSessionFailure() when registrationSessionFailure != null:
return registrationSessionFailure(_that);case StorageFailure() when storageFailure != null:
return storageFailure(_that);case StorageReadFailure() when storageReadFailure != null:
return storageReadFailure(_that);case DatabaseFailure() when databaseFailure != null:
return databaseFailure(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  invalidEmail,TResult Function()?  invalidPassword,TResult Function()?  passwordMismatch,TResult Function()?  emailAlreadyInUse,TResult Function()?  invalidCredentials,TResult Function()?  registrationSessionFailure,TResult Function()?  storageFailure,TResult Function()?  storageReadFailure,TResult Function()?  databaseFailure,required TResult orElse(),}) {final _that = this;
switch (_that) {
case InvalidEmail() when invalidEmail != null:
return invalidEmail();case InvalidPassword() when invalidPassword != null:
return invalidPassword();case PasswordMismatch() when passwordMismatch != null:
return passwordMismatch();case EmailAlreadyInUse() when emailAlreadyInUse != null:
return emailAlreadyInUse();case InvalidCredentials() when invalidCredentials != null:
return invalidCredentials();case RegistrationSessionFailure() when registrationSessionFailure != null:
return registrationSessionFailure();case StorageFailure() when storageFailure != null:
return storageFailure();case StorageReadFailure() when storageReadFailure != null:
return storageReadFailure();case DatabaseFailure() when databaseFailure != null:
return databaseFailure();case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  invalidEmail,required TResult Function()  invalidPassword,required TResult Function()  passwordMismatch,required TResult Function()  emailAlreadyInUse,required TResult Function()  invalidCredentials,required TResult Function()  registrationSessionFailure,required TResult Function()  storageFailure,required TResult Function()  storageReadFailure,required TResult Function()  databaseFailure,}) {final _that = this;
switch (_that) {
case InvalidEmail():
return invalidEmail();case InvalidPassword():
return invalidPassword();case PasswordMismatch():
return passwordMismatch();case EmailAlreadyInUse():
return emailAlreadyInUse();case InvalidCredentials():
return invalidCredentials();case RegistrationSessionFailure():
return registrationSessionFailure();case StorageFailure():
return storageFailure();case StorageReadFailure():
return storageReadFailure();case DatabaseFailure():
return databaseFailure();}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  invalidEmail,TResult? Function()?  invalidPassword,TResult? Function()?  passwordMismatch,TResult? Function()?  emailAlreadyInUse,TResult? Function()?  invalidCredentials,TResult? Function()?  registrationSessionFailure,TResult? Function()?  storageFailure,TResult? Function()?  storageReadFailure,TResult? Function()?  databaseFailure,}) {final _that = this;
switch (_that) {
case InvalidEmail() when invalidEmail != null:
return invalidEmail();case InvalidPassword() when invalidPassword != null:
return invalidPassword();case PasswordMismatch() when passwordMismatch != null:
return passwordMismatch();case EmailAlreadyInUse() when emailAlreadyInUse != null:
return emailAlreadyInUse();case InvalidCredentials() when invalidCredentials != null:
return invalidCredentials();case RegistrationSessionFailure() when registrationSessionFailure != null:
return registrationSessionFailure();case StorageFailure() when storageFailure != null:
return storageFailure();case StorageReadFailure() when storageReadFailure != null:
return storageReadFailure();case DatabaseFailure() when databaseFailure != null:
return databaseFailure();case _:
  return null;

}
}

}

/// @nodoc


class InvalidEmail extends AuthFailure {
  const InvalidEmail(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InvalidEmail);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AuthFailure.invalidEmail()';
}


}




/// @nodoc


class InvalidPassword extends AuthFailure {
  const InvalidPassword(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InvalidPassword);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AuthFailure.invalidPassword()';
}


}




/// @nodoc


class PasswordMismatch extends AuthFailure {
  const PasswordMismatch(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PasswordMismatch);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AuthFailure.passwordMismatch()';
}


}




/// @nodoc


class EmailAlreadyInUse extends AuthFailure {
  const EmailAlreadyInUse(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is EmailAlreadyInUse);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AuthFailure.emailAlreadyInUse()';
}


}




/// @nodoc


class InvalidCredentials extends AuthFailure {
  const InvalidCredentials(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InvalidCredentials);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AuthFailure.invalidCredentials()';
}


}




/// @nodoc


class RegistrationSessionFailure extends AuthFailure {
  const RegistrationSessionFailure(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is RegistrationSessionFailure);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AuthFailure.registrationSessionFailure()';
}


}




/// @nodoc


class StorageFailure extends AuthFailure {
  const StorageFailure(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is StorageFailure);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AuthFailure.storageFailure()';
}


}




/// @nodoc


class StorageReadFailure extends AuthFailure {
  const StorageReadFailure(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is StorageReadFailure);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AuthFailure.storageReadFailure()';
}


}




/// @nodoc


class DatabaseFailure extends AuthFailure {
  const DatabaseFailure(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DatabaseFailure);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AuthFailure.databaseFailure()';
}


}




// dart format on
