// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'auth_event.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AuthEvent {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AuthEvent);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AuthEvent()';
}


}

/// @nodoc
class $AuthEventCopyWith<$Res>  {
$AuthEventCopyWith(AuthEvent _, $Res Function(AuthEvent) __);
}


/// Adds pattern-matching-related methods to [AuthEvent].
extension AuthEventPatterns on AuthEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( AuthStarted value)?  started,TResult Function( AuthSignedIn value)?  signedIn,TResult Function( AuthRegistrationSessionFailed value)?  registrationSessionFailed,TResult Function( AuthSignedOut value)?  signedOut,TResult Function( AuthLogoutRequested value)?  logoutRequested,TResult Function( AuthFailureCleared value)?  failureCleared,required TResult orElse(),}){
final _that = this;
switch (_that) {
case AuthStarted() when started != null:
return started(_that);case AuthSignedIn() when signedIn != null:
return signedIn(_that);case AuthRegistrationSessionFailed() when registrationSessionFailed != null:
return registrationSessionFailed(_that);case AuthSignedOut() when signedOut != null:
return signedOut(_that);case AuthLogoutRequested() when logoutRequested != null:
return logoutRequested(_that);case AuthFailureCleared() when failureCleared != null:
return failureCleared(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( AuthStarted value)  started,required TResult Function( AuthSignedIn value)  signedIn,required TResult Function( AuthRegistrationSessionFailed value)  registrationSessionFailed,required TResult Function( AuthSignedOut value)  signedOut,required TResult Function( AuthLogoutRequested value)  logoutRequested,required TResult Function( AuthFailureCleared value)  failureCleared,}){
final _that = this;
switch (_that) {
case AuthStarted():
return started(_that);case AuthSignedIn():
return signedIn(_that);case AuthRegistrationSessionFailed():
return registrationSessionFailed(_that);case AuthSignedOut():
return signedOut(_that);case AuthLogoutRequested():
return logoutRequested(_that);case AuthFailureCleared():
return failureCleared(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( AuthStarted value)?  started,TResult? Function( AuthSignedIn value)?  signedIn,TResult? Function( AuthRegistrationSessionFailed value)?  registrationSessionFailed,TResult? Function( AuthSignedOut value)?  signedOut,TResult? Function( AuthLogoutRequested value)?  logoutRequested,TResult? Function( AuthFailureCleared value)?  failureCleared,}){
final _that = this;
switch (_that) {
case AuthStarted() when started != null:
return started(_that);case AuthSignedIn() when signedIn != null:
return signedIn(_that);case AuthRegistrationSessionFailed() when registrationSessionFailed != null:
return registrationSessionFailed(_that);case AuthSignedOut() when signedOut != null:
return signedOut(_that);case AuthLogoutRequested() when logoutRequested != null:
return logoutRequested(_that);case AuthFailureCleared() when failureCleared != null:
return failureCleared(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  started,TResult Function( User user)?  signedIn,TResult Function()?  registrationSessionFailed,TResult Function()?  signedOut,TResult Function()?  logoutRequested,TResult Function()?  failureCleared,required TResult orElse(),}) {final _that = this;
switch (_that) {
case AuthStarted() when started != null:
return started();case AuthSignedIn() when signedIn != null:
return signedIn(_that.user);case AuthRegistrationSessionFailed() when registrationSessionFailed != null:
return registrationSessionFailed();case AuthSignedOut() when signedOut != null:
return signedOut();case AuthLogoutRequested() when logoutRequested != null:
return logoutRequested();case AuthFailureCleared() when failureCleared != null:
return failureCleared();case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  started,required TResult Function( User user)  signedIn,required TResult Function()  registrationSessionFailed,required TResult Function()  signedOut,required TResult Function()  logoutRequested,required TResult Function()  failureCleared,}) {final _that = this;
switch (_that) {
case AuthStarted():
return started();case AuthSignedIn():
return signedIn(_that.user);case AuthRegistrationSessionFailed():
return registrationSessionFailed();case AuthSignedOut():
return signedOut();case AuthLogoutRequested():
return logoutRequested();case AuthFailureCleared():
return failureCleared();}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  started,TResult? Function( User user)?  signedIn,TResult? Function()?  registrationSessionFailed,TResult? Function()?  signedOut,TResult? Function()?  logoutRequested,TResult? Function()?  failureCleared,}) {final _that = this;
switch (_that) {
case AuthStarted() when started != null:
return started();case AuthSignedIn() when signedIn != null:
return signedIn(_that.user);case AuthRegistrationSessionFailed() when registrationSessionFailed != null:
return registrationSessionFailed();case AuthSignedOut() when signedOut != null:
return signedOut();case AuthLogoutRequested() when logoutRequested != null:
return logoutRequested();case AuthFailureCleared() when failureCleared != null:
return failureCleared();case _:
  return null;

}
}

}

/// @nodoc


class AuthStarted implements AuthEvent {
  const AuthStarted();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AuthStarted);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AuthEvent.started()';
}


}




/// @nodoc


class AuthSignedIn implements AuthEvent {
  const AuthSignedIn(this.user);
  

 final  User user;

/// Create a copy of AuthEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AuthSignedInCopyWith<AuthSignedIn> get copyWith => _$AuthSignedInCopyWithImpl<AuthSignedIn>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AuthSignedIn&&(identical(other.user, user) || other.user == user));
}


@override
int get hashCode {
    return Object.hash(runtimeType,user);
}

@override
String toString() {
    return 'AuthEvent.signedIn(user: $user)';
}


}

/// @nodoc
abstract mixin class $AuthSignedInCopyWith<$Res> implements $AuthEventCopyWith<$Res> {
  factory $AuthSignedInCopyWith(AuthSignedIn value, $Res Function(AuthSignedIn) _then) = _$AuthSignedInCopyWithImpl;
@useResult
$Res call({
 User user
});


$UserCopyWith<$Res> get user;

}
/// @nodoc
class _$AuthSignedInCopyWithImpl<$Res>
    implements $AuthSignedInCopyWith<$Res> {
  _$AuthSignedInCopyWithImpl(this._self, this._then);

  final AuthSignedIn _self;
  final $Res Function(AuthSignedIn) _then;

/// Create a copy of AuthEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? user = null,}) {
  return _then(AuthSignedIn(
null == user ? _self.user : user // ignore: cast_nullable_to_non_nullable
as User,
  ));
}

/// Create a copy of AuthEvent
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$UserCopyWith<$Res> get user {
  
  return $UserCopyWith<$Res>(_self.user, (value) {
    return _then(_self.copyWith(user: value));
  });
}
}

/// @nodoc


class AuthRegistrationSessionFailed implements AuthEvent {
  const AuthRegistrationSessionFailed();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AuthRegistrationSessionFailed);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AuthEvent.registrationSessionFailed()';
}


}




/// @nodoc


class AuthSignedOut implements AuthEvent {
  const AuthSignedOut();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AuthSignedOut);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AuthEvent.signedOut()';
}


}




/// @nodoc


class AuthLogoutRequested implements AuthEvent {
  const AuthLogoutRequested();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AuthLogoutRequested);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AuthEvent.logoutRequested()';
}


}




/// @nodoc


class AuthFailureCleared implements AuthEvent {
  const AuthFailureCleared();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AuthFailureCleared);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AuthEvent.failureCleared()';
}


}




// dart format on
