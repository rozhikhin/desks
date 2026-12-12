// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'backup_failure.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BackupFailure {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BackupFailure);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BackupFailure()';
}


}

/// @nodoc
class $BackupFailureCopyWith<$Res>  {
$BackupFailureCopyWith(BackupFailure _, $Res Function(BackupFailure) __);
}


/// Adds pattern-matching-related methods to [BackupFailure].
extension BackupFailurePatterns on BackupFailure {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( BackupDisabled value)?  backupDisabled,TResult Function( EmptyDirectoryPath value)?  emptyDirectoryPath,TResult Function( InvalidDirectoryPath value)?  invalidDirectoryPath,TResult Function( InvalidRetentionDays value)?  invalidRetentionDays,TResult Function( DirectoryNotAccessible value)?  directoryNotAccessible,TResult Function( BackupAlreadyInProgress value)?  backupAlreadyInProgress,TResult Function( BackupFailed value)?  backupFailed,TResult Function( BackupDatabaseFailure value)?  databaseFailure,required TResult orElse(),}){
final _that = this;
switch (_that) {
case BackupDisabled() when backupDisabled != null:
return backupDisabled(_that);case EmptyDirectoryPath() when emptyDirectoryPath != null:
return emptyDirectoryPath(_that);case InvalidDirectoryPath() when invalidDirectoryPath != null:
return invalidDirectoryPath(_that);case InvalidRetentionDays() when invalidRetentionDays != null:
return invalidRetentionDays(_that);case DirectoryNotAccessible() when directoryNotAccessible != null:
return directoryNotAccessible(_that);case BackupAlreadyInProgress() when backupAlreadyInProgress != null:
return backupAlreadyInProgress(_that);case BackupFailed() when backupFailed != null:
return backupFailed(_that);case BackupDatabaseFailure() when databaseFailure != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( BackupDisabled value)  backupDisabled,required TResult Function( EmptyDirectoryPath value)  emptyDirectoryPath,required TResult Function( InvalidDirectoryPath value)  invalidDirectoryPath,required TResult Function( InvalidRetentionDays value)  invalidRetentionDays,required TResult Function( DirectoryNotAccessible value)  directoryNotAccessible,required TResult Function( BackupAlreadyInProgress value)  backupAlreadyInProgress,required TResult Function( BackupFailed value)  backupFailed,required TResult Function( BackupDatabaseFailure value)  databaseFailure,}){
final _that = this;
switch (_that) {
case BackupDisabled():
return backupDisabled(_that);case EmptyDirectoryPath():
return emptyDirectoryPath(_that);case InvalidDirectoryPath():
return invalidDirectoryPath(_that);case InvalidRetentionDays():
return invalidRetentionDays(_that);case DirectoryNotAccessible():
return directoryNotAccessible(_that);case BackupAlreadyInProgress():
return backupAlreadyInProgress(_that);case BackupFailed():
return backupFailed(_that);case BackupDatabaseFailure():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( BackupDisabled value)?  backupDisabled,TResult? Function( EmptyDirectoryPath value)?  emptyDirectoryPath,TResult? Function( InvalidDirectoryPath value)?  invalidDirectoryPath,TResult? Function( InvalidRetentionDays value)?  invalidRetentionDays,TResult? Function( DirectoryNotAccessible value)?  directoryNotAccessible,TResult? Function( BackupAlreadyInProgress value)?  backupAlreadyInProgress,TResult? Function( BackupFailed value)?  backupFailed,TResult? Function( BackupDatabaseFailure value)?  databaseFailure,}){
final _that = this;
switch (_that) {
case BackupDisabled() when backupDisabled != null:
return backupDisabled(_that);case EmptyDirectoryPath() when emptyDirectoryPath != null:
return emptyDirectoryPath(_that);case InvalidDirectoryPath() when invalidDirectoryPath != null:
return invalidDirectoryPath(_that);case InvalidRetentionDays() when invalidRetentionDays != null:
return invalidRetentionDays(_that);case DirectoryNotAccessible() when directoryNotAccessible != null:
return directoryNotAccessible(_that);case BackupAlreadyInProgress() when backupAlreadyInProgress != null:
return backupAlreadyInProgress(_that);case BackupFailed() when backupFailed != null:
return backupFailed(_that);case BackupDatabaseFailure() when databaseFailure != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  backupDisabled,TResult Function()?  emptyDirectoryPath,TResult Function()?  invalidDirectoryPath,TResult Function()?  invalidRetentionDays,TResult Function()?  directoryNotAccessible,TResult Function()?  backupAlreadyInProgress,TResult Function()?  backupFailed,TResult Function()?  databaseFailure,required TResult orElse(),}) {final _that = this;
switch (_that) {
case BackupDisabled() when backupDisabled != null:
return backupDisabled();case EmptyDirectoryPath() when emptyDirectoryPath != null:
return emptyDirectoryPath();case InvalidDirectoryPath() when invalidDirectoryPath != null:
return invalidDirectoryPath();case InvalidRetentionDays() when invalidRetentionDays != null:
return invalidRetentionDays();case DirectoryNotAccessible() when directoryNotAccessible != null:
return directoryNotAccessible();case BackupAlreadyInProgress() when backupAlreadyInProgress != null:
return backupAlreadyInProgress();case BackupFailed() when backupFailed != null:
return backupFailed();case BackupDatabaseFailure() when databaseFailure != null:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  backupDisabled,required TResult Function()  emptyDirectoryPath,required TResult Function()  invalidDirectoryPath,required TResult Function()  invalidRetentionDays,required TResult Function()  directoryNotAccessible,required TResult Function()  backupAlreadyInProgress,required TResult Function()  backupFailed,required TResult Function()  databaseFailure,}) {final _that = this;
switch (_that) {
case BackupDisabled():
return backupDisabled();case EmptyDirectoryPath():
return emptyDirectoryPath();case InvalidDirectoryPath():
return invalidDirectoryPath();case InvalidRetentionDays():
return invalidRetentionDays();case DirectoryNotAccessible():
return directoryNotAccessible();case BackupAlreadyInProgress():
return backupAlreadyInProgress();case BackupFailed():
return backupFailed();case BackupDatabaseFailure():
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  backupDisabled,TResult? Function()?  emptyDirectoryPath,TResult? Function()?  invalidDirectoryPath,TResult? Function()?  invalidRetentionDays,TResult? Function()?  directoryNotAccessible,TResult? Function()?  backupAlreadyInProgress,TResult? Function()?  backupFailed,TResult? Function()?  databaseFailure,}) {final _that = this;
switch (_that) {
case BackupDisabled() when backupDisabled != null:
return backupDisabled();case EmptyDirectoryPath() when emptyDirectoryPath != null:
return emptyDirectoryPath();case InvalidDirectoryPath() when invalidDirectoryPath != null:
return invalidDirectoryPath();case InvalidRetentionDays() when invalidRetentionDays != null:
return invalidRetentionDays();case DirectoryNotAccessible() when directoryNotAccessible != null:
return directoryNotAccessible();case BackupAlreadyInProgress() when backupAlreadyInProgress != null:
return backupAlreadyInProgress();case BackupFailed() when backupFailed != null:
return backupFailed();case BackupDatabaseFailure() when databaseFailure != null:
return databaseFailure();case _:
  return null;

}
}

}

/// @nodoc


class BackupDisabled extends BackupFailure {
  const BackupDisabled(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BackupDisabled);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BackupFailure.backupDisabled()';
}


}




/// @nodoc


class EmptyDirectoryPath extends BackupFailure {
  const EmptyDirectoryPath(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is EmptyDirectoryPath);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BackupFailure.emptyDirectoryPath()';
}


}




/// @nodoc


class InvalidDirectoryPath extends BackupFailure {
  const InvalidDirectoryPath(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InvalidDirectoryPath);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BackupFailure.invalidDirectoryPath()';
}


}




/// @nodoc


class InvalidRetentionDays extends BackupFailure {
  const InvalidRetentionDays(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InvalidRetentionDays);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BackupFailure.invalidRetentionDays()';
}


}




/// @nodoc


class DirectoryNotAccessible extends BackupFailure {
  const DirectoryNotAccessible(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DirectoryNotAccessible);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BackupFailure.directoryNotAccessible()';
}


}




/// @nodoc


class BackupAlreadyInProgress extends BackupFailure {
  const BackupAlreadyInProgress(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BackupAlreadyInProgress);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BackupFailure.backupAlreadyInProgress()';
}


}




/// @nodoc


class BackupFailed extends BackupFailure {
  const BackupFailed(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BackupFailed);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BackupFailure.backupFailed()';
}


}




/// @nodoc


class BackupDatabaseFailure extends BackupFailure {
  const BackupDatabaseFailure(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is BackupDatabaseFailure);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'BackupFailure.databaseFailure()';
}


}




// dart format on
