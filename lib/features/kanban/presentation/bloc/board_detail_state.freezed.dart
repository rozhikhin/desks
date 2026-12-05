// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'board_detail_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BoardDetailState {

 bool get isLoading; BoardDetail? get detail; bool get notFound; KanbanFailure? get loadFailure; bool get isSubmittingList; KanbanFailure? get listFailure; int get listCreatedNonce; bool get isSubmittingCard; KanbanFailure? get cardFailure; int get cardCreatedNonce;
/// Create a copy of BoardDetailState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardDetailStateCopyWith<BoardDetailState> get copyWith => _$BoardDetailStateCopyWithImpl<BoardDetailState>(this as BoardDetailState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BoardDetailState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardDetailState&&(identical(other.isLoading, _this.isLoading) || other.isLoading == _this.isLoading)&&(identical(other.detail, _this.detail) || other.detail == _this.detail)&&(identical(other.notFound, _this.notFound) || other.notFound == _this.notFound)&&(identical(other.loadFailure, _this.loadFailure) || other.loadFailure == _this.loadFailure)&&(identical(other.isSubmittingList, _this.isSubmittingList) || other.isSubmittingList == _this.isSubmittingList)&&(identical(other.listFailure, _this.listFailure) || other.listFailure == _this.listFailure)&&(identical(other.listCreatedNonce, _this.listCreatedNonce) || other.listCreatedNonce == _this.listCreatedNonce)&&(identical(other.isSubmittingCard, _this.isSubmittingCard) || other.isSubmittingCard == _this.isSubmittingCard)&&(identical(other.cardFailure, _this.cardFailure) || other.cardFailure == _this.cardFailure)&&(identical(other.cardCreatedNonce, _this.cardCreatedNonce) || other.cardCreatedNonce == _this.cardCreatedNonce));
}


@override
int get hashCode {
  final _this = this as BoardDetailState;
  return Object.hash(runtimeType,_this.isLoading,_this.detail,_this.notFound,_this.loadFailure,_this.isSubmittingList,_this.listFailure,_this.listCreatedNonce,_this.isSubmittingCard,_this.cardFailure,_this.cardCreatedNonce);
}

@override
String toString() {
  final _this = this as BoardDetailState;
  return 'BoardDetailState(isLoading: ${_this.isLoading}, detail: ${_this.detail}, notFound: ${_this.notFound}, loadFailure: ${_this.loadFailure}, isSubmittingList: ${_this.isSubmittingList}, listFailure: ${_this.listFailure}, listCreatedNonce: ${_this.listCreatedNonce}, isSubmittingCard: ${_this.isSubmittingCard}, cardFailure: ${_this.cardFailure}, cardCreatedNonce: ${_this.cardCreatedNonce})';
}


}

/// @nodoc
abstract mixin class $BoardDetailStateCopyWith<$Res>  {
  factory $BoardDetailStateCopyWith(BoardDetailState value, $Res Function(BoardDetailState) _then) = _$BoardDetailStateCopyWithImpl;
@useResult
$Res call({
 bool isLoading, BoardDetail? detail, bool notFound, KanbanFailure? loadFailure, bool isSubmittingList, KanbanFailure? listFailure, int listCreatedNonce, bool isSubmittingCard, KanbanFailure? cardFailure, int cardCreatedNonce
});


$BoardDetailCopyWith<$Res>? get detail;$KanbanFailureCopyWith<$Res>? get loadFailure;$KanbanFailureCopyWith<$Res>? get listFailure;$KanbanFailureCopyWith<$Res>? get cardFailure;

}
/// @nodoc
class _$BoardDetailStateCopyWithImpl<$Res>
    implements $BoardDetailStateCopyWith<$Res> {
  _$BoardDetailStateCopyWithImpl(this._self, this._then);

  final BoardDetailState _self;
  final $Res Function(BoardDetailState) _then;

/// Create a copy of BoardDetailState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isLoading = null,Object? detail = freezed,Object? notFound = null,Object? loadFailure = freezed,Object? isSubmittingList = null,Object? listFailure = freezed,Object? listCreatedNonce = null,Object? isSubmittingCard = null,Object? cardFailure = freezed,Object? cardCreatedNonce = null,}) {
  return _then(BoardDetailState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,detail: freezed == detail ? _self.detail : detail // ignore: cast_nullable_to_non_nullable
as BoardDetail?,notFound: null == notFound ? _self.notFound : notFound // ignore: cast_nullable_to_non_nullable
as bool,loadFailure: freezed == loadFailure ? _self.loadFailure : loadFailure // ignore: cast_nullable_to_non_nullable
as KanbanFailure?,isSubmittingList: null == isSubmittingList ? _self.isSubmittingList : isSubmittingList // ignore: cast_nullable_to_non_nullable
as bool,listFailure: freezed == listFailure ? _self.listFailure : listFailure // ignore: cast_nullable_to_non_nullable
as KanbanFailure?,listCreatedNonce: null == listCreatedNonce ? _self.listCreatedNonce : listCreatedNonce // ignore: cast_nullable_to_non_nullable
as int,isSubmittingCard: null == isSubmittingCard ? _self.isSubmittingCard : isSubmittingCard // ignore: cast_nullable_to_non_nullable
as bool,cardFailure: freezed == cardFailure ? _self.cardFailure : cardFailure // ignore: cast_nullable_to_non_nullable
as KanbanFailure?,cardCreatedNonce: null == cardCreatedNonce ? _self.cardCreatedNonce : cardCreatedNonce // ignore: cast_nullable_to_non_nullable
as int,
  ));
}
/// Create a copy of BoardDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BoardDetailCopyWith<$Res>? get detail {
    if (_self.detail == null) {
    return null;
  }

  return $BoardDetailCopyWith<$Res>(_self.detail!, (value) {
    return _then(_self.copyWith(detail: value));
  });
}/// Create a copy of BoardDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$KanbanFailureCopyWith<$Res>? get loadFailure {
    if (_self.loadFailure == null) {
    return null;
  }

  return $KanbanFailureCopyWith<$Res>(_self.loadFailure!, (value) {
    return _then(_self.copyWith(loadFailure: value));
  });
}/// Create a copy of BoardDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$KanbanFailureCopyWith<$Res>? get listFailure {
    if (_self.listFailure == null) {
    return null;
  }

  return $KanbanFailureCopyWith<$Res>(_self.listFailure!, (value) {
    return _then(_self.copyWith(listFailure: value));
  });
}/// Create a copy of BoardDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$KanbanFailureCopyWith<$Res>? get cardFailure {
    if (_self.cardFailure == null) {
    return null;
  }

  return $KanbanFailureCopyWith<$Res>(_self.cardFailure!, (value) {
    return _then(_self.copyWith(cardFailure: value));
  });
}
}


/// Adds pattern-matching-related methods to [BoardDetailState].
extension BoardDetailStatePatterns on BoardDetailState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BoardDetailState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BoardDetailState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BoardDetailState value)  $default,){
final _that = this;
switch (_that) {
case _BoardDetailState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BoardDetailState value)?  $default,){
final _that = this;
switch (_that) {
case _BoardDetailState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool isLoading,  BoardDetail? detail,  bool notFound,  KanbanFailure? loadFailure,  bool isSubmittingList,  KanbanFailure? listFailure,  int listCreatedNonce,  bool isSubmittingCard,  KanbanFailure? cardFailure,  int cardCreatedNonce)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BoardDetailState() when $default != null:
return $default(_that.isLoading,_that.detail,_that.notFound,_that.loadFailure,_that.isSubmittingList,_that.listFailure,_that.listCreatedNonce,_that.isSubmittingCard,_that.cardFailure,_that.cardCreatedNonce);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool isLoading,  BoardDetail? detail,  bool notFound,  KanbanFailure? loadFailure,  bool isSubmittingList,  KanbanFailure? listFailure,  int listCreatedNonce,  bool isSubmittingCard,  KanbanFailure? cardFailure,  int cardCreatedNonce)  $default,) {final _that = this;
switch (_that) {
case _BoardDetailState():
return $default(_that.isLoading,_that.detail,_that.notFound,_that.loadFailure,_that.isSubmittingList,_that.listFailure,_that.listCreatedNonce,_that.isSubmittingCard,_that.cardFailure,_that.cardCreatedNonce);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool isLoading,  BoardDetail? detail,  bool notFound,  KanbanFailure? loadFailure,  bool isSubmittingList,  KanbanFailure? listFailure,  int listCreatedNonce,  bool isSubmittingCard,  KanbanFailure? cardFailure,  int cardCreatedNonce)?  $default,) {final _that = this;
switch (_that) {
case _BoardDetailState() when $default != null:
return $default(_that.isLoading,_that.detail,_that.notFound,_that.loadFailure,_that.isSubmittingList,_that.listFailure,_that.listCreatedNonce,_that.isSubmittingCard,_that.cardFailure,_that.cardCreatedNonce);case _:
  return null;

}
}

}

/// @nodoc


class _BoardDetailState implements BoardDetailState {
  const _BoardDetailState({this.isLoading = true, this.detail, this.notFound = false, this.loadFailure, this.isSubmittingList = false, this.listFailure, this.listCreatedNonce = 0, this.isSubmittingCard = false, this.cardFailure, this.cardCreatedNonce = 0});
  

@override@JsonKey() final  bool isLoading;
@override final  BoardDetail? detail;
@override@JsonKey() final  bool notFound;
@override final  KanbanFailure? loadFailure;
@override@JsonKey() final  bool isSubmittingList;
@override final  KanbanFailure? listFailure;
@override@JsonKey() final  int listCreatedNonce;
@override@JsonKey() final  bool isSubmittingCard;
@override final  KanbanFailure? cardFailure;
@override@JsonKey() final  int cardCreatedNonce;

/// Create a copy of BoardDetailState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BoardDetailStateCopyWith<_BoardDetailState> get copyWith => __$BoardDetailStateCopyWithImpl<_BoardDetailState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BoardDetailState&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.detail, detail) || other.detail == detail)&&(identical(other.notFound, notFound) || other.notFound == notFound)&&(identical(other.loadFailure, loadFailure) || other.loadFailure == loadFailure)&&(identical(other.isSubmittingList, isSubmittingList) || other.isSubmittingList == isSubmittingList)&&(identical(other.listFailure, listFailure) || other.listFailure == listFailure)&&(identical(other.listCreatedNonce, listCreatedNonce) || other.listCreatedNonce == listCreatedNonce)&&(identical(other.isSubmittingCard, isSubmittingCard) || other.isSubmittingCard == isSubmittingCard)&&(identical(other.cardFailure, cardFailure) || other.cardFailure == cardFailure)&&(identical(other.cardCreatedNonce, cardCreatedNonce) || other.cardCreatedNonce == cardCreatedNonce));
}


@override
int get hashCode {
    return Object.hash(runtimeType,isLoading,detail,notFound,loadFailure,isSubmittingList,listFailure,listCreatedNonce,isSubmittingCard,cardFailure,cardCreatedNonce);
}

@override
String toString() {
    return 'BoardDetailState(isLoading: $isLoading, detail: $detail, notFound: $notFound, loadFailure: $loadFailure, isSubmittingList: $isSubmittingList, listFailure: $listFailure, listCreatedNonce: $listCreatedNonce, isSubmittingCard: $isSubmittingCard, cardFailure: $cardFailure, cardCreatedNonce: $cardCreatedNonce)';
}


}

/// @nodoc
abstract mixin class _$BoardDetailStateCopyWith<$Res> implements $BoardDetailStateCopyWith<$Res> {
  factory _$BoardDetailStateCopyWith(_BoardDetailState value, $Res Function(_BoardDetailState) _then) = __$BoardDetailStateCopyWithImpl;
@override @useResult
$Res call({
 bool isLoading, BoardDetail? detail, bool notFound, KanbanFailure? loadFailure, bool isSubmittingList, KanbanFailure? listFailure, int listCreatedNonce, bool isSubmittingCard, KanbanFailure? cardFailure, int cardCreatedNonce
});


@override $BoardDetailCopyWith<$Res>? get detail;@override $KanbanFailureCopyWith<$Res>? get loadFailure;@override $KanbanFailureCopyWith<$Res>? get listFailure;@override $KanbanFailureCopyWith<$Res>? get cardFailure;

}
/// @nodoc
class __$BoardDetailStateCopyWithImpl<$Res>
    implements _$BoardDetailStateCopyWith<$Res> {
  __$BoardDetailStateCopyWithImpl(this._self, this._then);

  final _BoardDetailState _self;
  final $Res Function(_BoardDetailState) _then;

/// Create a copy of BoardDetailState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isLoading = null,Object? detail = freezed,Object? notFound = null,Object? loadFailure = freezed,Object? isSubmittingList = null,Object? listFailure = freezed,Object? listCreatedNonce = null,Object? isSubmittingCard = null,Object? cardFailure = freezed,Object? cardCreatedNonce = null,}) {
  return _then(_BoardDetailState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,detail: freezed == detail ? _self.detail : detail // ignore: cast_nullable_to_non_nullable
as BoardDetail?,notFound: null == notFound ? _self.notFound : notFound // ignore: cast_nullable_to_non_nullable
as bool,loadFailure: freezed == loadFailure ? _self.loadFailure : loadFailure // ignore: cast_nullable_to_non_nullable
as KanbanFailure?,isSubmittingList: null == isSubmittingList ? _self.isSubmittingList : isSubmittingList // ignore: cast_nullable_to_non_nullable
as bool,listFailure: freezed == listFailure ? _self.listFailure : listFailure // ignore: cast_nullable_to_non_nullable
as KanbanFailure?,listCreatedNonce: null == listCreatedNonce ? _self.listCreatedNonce : listCreatedNonce // ignore: cast_nullable_to_non_nullable
as int,isSubmittingCard: null == isSubmittingCard ? _self.isSubmittingCard : isSubmittingCard // ignore: cast_nullable_to_non_nullable
as bool,cardFailure: freezed == cardFailure ? _self.cardFailure : cardFailure // ignore: cast_nullable_to_non_nullable
as KanbanFailure?,cardCreatedNonce: null == cardCreatedNonce ? _self.cardCreatedNonce : cardCreatedNonce // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

/// Create a copy of BoardDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BoardDetailCopyWith<$Res>? get detail {
    if (_self.detail == null) {
    return null;
  }

  return $BoardDetailCopyWith<$Res>(_self.detail!, (value) {
    return _then(_self.copyWith(detail: value));
  });
}/// Create a copy of BoardDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$KanbanFailureCopyWith<$Res>? get loadFailure {
    if (_self.loadFailure == null) {
    return null;
  }

  return $KanbanFailureCopyWith<$Res>(_self.loadFailure!, (value) {
    return _then(_self.copyWith(loadFailure: value));
  });
}/// Create a copy of BoardDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$KanbanFailureCopyWith<$Res>? get listFailure {
    if (_self.listFailure == null) {
    return null;
  }

  return $KanbanFailureCopyWith<$Res>(_self.listFailure!, (value) {
    return _then(_self.copyWith(listFailure: value));
  });
}/// Create a copy of BoardDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$KanbanFailureCopyWith<$Res>? get cardFailure {
    if (_self.cardFailure == null) {
    return null;
  }

  return $KanbanFailureCopyWith<$Res>(_self.cardFailure!, (value) {
    return _then(_self.copyWith(cardFailure: value));
  });
}
}

// dart format on
