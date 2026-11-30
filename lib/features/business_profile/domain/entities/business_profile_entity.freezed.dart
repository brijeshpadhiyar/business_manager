// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'business_profile_entity.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BusinessProfileEntity {

 String get id; String get nameEn;/// Always equal to [nameEn] from schema v14; kept for sync and backups.
 String get nameGu; String? get ownerName; String? get phone; String? get address; String? get logoAttachmentId; BillingMode get defaultBillingMode; bool get isConfigured; BusinessType? get businessType; String? get gstin; String? get pan; String? get udyamNo; String? get email; String? get whatsapp; String? get city; String? get stateCode; String? get pinCode; double? get latitude; double? get longitude; String? get bankAccountName; String? get bankAccountNo; String? get bankIfsc; String? get bankName; String? get upiId; String? get challanPrefix; String? get slipFooter; int get createdAt; int get updatedAt;
/// Create a copy of BusinessProfileEntity
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BusinessProfileEntityCopyWith<BusinessProfileEntity> get copyWith => _$BusinessProfileEntityCopyWithImpl<BusinessProfileEntity>(this as BusinessProfileEntity, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BusinessProfileEntity;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BusinessProfileEntity&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.nameEn, _this.nameEn) || other.nameEn == _this.nameEn)&&(identical(other.nameGu, _this.nameGu) || other.nameGu == _this.nameGu)&&(identical(other.ownerName, _this.ownerName) || other.ownerName == _this.ownerName)&&(identical(other.phone, _this.phone) || other.phone == _this.phone)&&(identical(other.address, _this.address) || other.address == _this.address)&&(identical(other.logoAttachmentId, _this.logoAttachmentId) || other.logoAttachmentId == _this.logoAttachmentId)&&(identical(other.defaultBillingMode, _this.defaultBillingMode) || other.defaultBillingMode == _this.defaultBillingMode)&&(identical(other.isConfigured, _this.isConfigured) || other.isConfigured == _this.isConfigured)&&(identical(other.businessType, _this.businessType) || other.businessType == _this.businessType)&&(identical(other.gstin, _this.gstin) || other.gstin == _this.gstin)&&(identical(other.pan, _this.pan) || other.pan == _this.pan)&&(identical(other.udyamNo, _this.udyamNo) || other.udyamNo == _this.udyamNo)&&(identical(other.email, _this.email) || other.email == _this.email)&&(identical(other.whatsapp, _this.whatsapp) || other.whatsapp == _this.whatsapp)&&(identical(other.city, _this.city) || other.city == _this.city)&&(identical(other.stateCode, _this.stateCode) || other.stateCode == _this.stateCode)&&(identical(other.pinCode, _this.pinCode) || other.pinCode == _this.pinCode)&&(identical(other.latitude, _this.latitude) || other.latitude == _this.latitude)&&(identical(other.longitude, _this.longitude) || other.longitude == _this.longitude)&&(identical(other.bankAccountName, _this.bankAccountName) || other.bankAccountName == _this.bankAccountName)&&(identical(other.bankAccountNo, _this.bankAccountNo) || other.bankAccountNo == _this.bankAccountNo)&&(identical(other.bankIfsc, _this.bankIfsc) || other.bankIfsc == _this.bankIfsc)&&(identical(other.bankName, _this.bankName) || other.bankName == _this.bankName)&&(identical(other.upiId, _this.upiId) || other.upiId == _this.upiId)&&(identical(other.challanPrefix, _this.challanPrefix) || other.challanPrefix == _this.challanPrefix)&&(identical(other.slipFooter, _this.slipFooter) || other.slipFooter == _this.slipFooter)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt));
}


@override
int get hashCode {
  final _this = this as BusinessProfileEntity;
  return Object.hashAll([runtimeType,_this.id,_this.nameEn,_this.nameGu,_this.ownerName,_this.phone,_this.address,_this.logoAttachmentId,_this.defaultBillingMode,_this.isConfigured,_this.businessType,_this.gstin,_this.pan,_this.udyamNo,_this.email,_this.whatsapp,_this.city,_this.stateCode,_this.pinCode,_this.latitude,_this.longitude,_this.bankAccountName,_this.bankAccountNo,_this.bankIfsc,_this.bankName,_this.upiId,_this.challanPrefix,_this.slipFooter,_this.createdAt,_this.updatedAt]);
}

@override
String toString() {
  final _this = this as BusinessProfileEntity;
  return 'BusinessProfileEntity(id: ${_this.id}, nameEn: ${_this.nameEn}, nameGu: ${_this.nameGu}, ownerName: ${_this.ownerName}, phone: ${_this.phone}, address: ${_this.address}, logoAttachmentId: ${_this.logoAttachmentId}, defaultBillingMode: ${_this.defaultBillingMode}, isConfigured: ${_this.isConfigured}, businessType: ${_this.businessType}, gstin: ${_this.gstin}, pan: ${_this.pan}, udyamNo: ${_this.udyamNo}, email: ${_this.email}, whatsapp: ${_this.whatsapp}, city: ${_this.city}, stateCode: ${_this.stateCode}, pinCode: ${_this.pinCode}, latitude: ${_this.latitude}, longitude: ${_this.longitude}, bankAccountName: ${_this.bankAccountName}, bankAccountNo: ${_this.bankAccountNo}, bankIfsc: ${_this.bankIfsc}, bankName: ${_this.bankName}, upiId: ${_this.upiId}, challanPrefix: ${_this.challanPrefix}, slipFooter: ${_this.slipFooter}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt})';
}


}

/// @nodoc
abstract mixin class $BusinessProfileEntityCopyWith<$Res>  {
  factory $BusinessProfileEntityCopyWith(BusinessProfileEntity value, $Res Function(BusinessProfileEntity) _then) = _$BusinessProfileEntityCopyWithImpl;
@useResult
$Res call({
 String id, String nameEn, String nameGu, String? ownerName, String? phone, String? address, String? logoAttachmentId, BillingMode defaultBillingMode, bool isConfigured, BusinessType? businessType, String? gstin, String? pan, String? udyamNo, String? email, String? whatsapp, String? city, String? stateCode, String? pinCode, double? latitude, double? longitude, String? bankAccountName, String? bankAccountNo, String? bankIfsc, String? bankName, String? upiId, String? challanPrefix, String? slipFooter, int createdAt, int updatedAt
});




}
/// @nodoc
class _$BusinessProfileEntityCopyWithImpl<$Res>
    implements $BusinessProfileEntityCopyWith<$Res> {
  _$BusinessProfileEntityCopyWithImpl(this._self, this._then);

  final BusinessProfileEntity _self;
  final $Res Function(BusinessProfileEntity) _then;

/// Create a copy of BusinessProfileEntity
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? nameEn = null,Object? nameGu = null,Object? ownerName = freezed,Object? phone = freezed,Object? address = freezed,Object? logoAttachmentId = freezed,Object? defaultBillingMode = null,Object? isConfigured = null,Object? businessType = freezed,Object? gstin = freezed,Object? pan = freezed,Object? udyamNo = freezed,Object? email = freezed,Object? whatsapp = freezed,Object? city = freezed,Object? stateCode = freezed,Object? pinCode = freezed,Object? latitude = freezed,Object? longitude = freezed,Object? bankAccountName = freezed,Object? bankAccountNo = freezed,Object? bankIfsc = freezed,Object? bankName = freezed,Object? upiId = freezed,Object? challanPrefix = freezed,Object? slipFooter = freezed,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(BusinessProfileEntity(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,nameEn: null == nameEn ? _self.nameEn : nameEn // ignore: cast_nullable_to_non_nullable
as String,nameGu: null == nameGu ? _self.nameGu : nameGu // ignore: cast_nullable_to_non_nullable
as String,ownerName: freezed == ownerName ? _self.ownerName : ownerName // ignore: cast_nullable_to_non_nullable
as String?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,address: freezed == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String?,logoAttachmentId: freezed == logoAttachmentId ? _self.logoAttachmentId : logoAttachmentId // ignore: cast_nullable_to_non_nullable
as String?,defaultBillingMode: null == defaultBillingMode ? _self.defaultBillingMode : defaultBillingMode // ignore: cast_nullable_to_non_nullable
as BillingMode,isConfigured: null == isConfigured ? _self.isConfigured : isConfigured // ignore: cast_nullable_to_non_nullable
as bool,businessType: freezed == businessType ? _self.businessType : businessType // ignore: cast_nullable_to_non_nullable
as BusinessType?,gstin: freezed == gstin ? _self.gstin : gstin // ignore: cast_nullable_to_non_nullable
as String?,pan: freezed == pan ? _self.pan : pan // ignore: cast_nullable_to_non_nullable
as String?,udyamNo: freezed == udyamNo ? _self.udyamNo : udyamNo // ignore: cast_nullable_to_non_nullable
as String?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,whatsapp: freezed == whatsapp ? _self.whatsapp : whatsapp // ignore: cast_nullable_to_non_nullable
as String?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String?,stateCode: freezed == stateCode ? _self.stateCode : stateCode // ignore: cast_nullable_to_non_nullable
as String?,pinCode: freezed == pinCode ? _self.pinCode : pinCode // ignore: cast_nullable_to_non_nullable
as String?,latitude: freezed == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double?,longitude: freezed == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double?,bankAccountName: freezed == bankAccountName ? _self.bankAccountName : bankAccountName // ignore: cast_nullable_to_non_nullable
as String?,bankAccountNo: freezed == bankAccountNo ? _self.bankAccountNo : bankAccountNo // ignore: cast_nullable_to_non_nullable
as String?,bankIfsc: freezed == bankIfsc ? _self.bankIfsc : bankIfsc // ignore: cast_nullable_to_non_nullable
as String?,bankName: freezed == bankName ? _self.bankName : bankName // ignore: cast_nullable_to_non_nullable
as String?,upiId: freezed == upiId ? _self.upiId : upiId // ignore: cast_nullable_to_non_nullable
as String?,challanPrefix: freezed == challanPrefix ? _self.challanPrefix : challanPrefix // ignore: cast_nullable_to_non_nullable
as String?,slipFooter: freezed == slipFooter ? _self.slipFooter : slipFooter // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as int,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [BusinessProfileEntity].
extension BusinessProfileEntityPatterns on BusinessProfileEntity {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BusinessProfileEntity value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BusinessProfileEntity() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BusinessProfileEntity value)  $default,){
final _that = this;
switch (_that) {
case _BusinessProfileEntity():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BusinessProfileEntity value)?  $default,){
final _that = this;
switch (_that) {
case _BusinessProfileEntity() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String nameEn,  String nameGu,  String? ownerName,  String? phone,  String? address,  String? logoAttachmentId,  BillingMode defaultBillingMode,  bool isConfigured,  BusinessType? businessType,  String? gstin,  String? pan,  String? udyamNo,  String? email,  String? whatsapp,  String? city,  String? stateCode,  String? pinCode,  double? latitude,  double? longitude,  String? bankAccountName,  String? bankAccountNo,  String? bankIfsc,  String? bankName,  String? upiId,  String? challanPrefix,  String? slipFooter,  int createdAt,  int updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BusinessProfileEntity() when $default != null:
return $default(_that.id,_that.nameEn,_that.nameGu,_that.ownerName,_that.phone,_that.address,_that.logoAttachmentId,_that.defaultBillingMode,_that.isConfigured,_that.businessType,_that.gstin,_that.pan,_that.udyamNo,_that.email,_that.whatsapp,_that.city,_that.stateCode,_that.pinCode,_that.latitude,_that.longitude,_that.bankAccountName,_that.bankAccountNo,_that.bankIfsc,_that.bankName,_that.upiId,_that.challanPrefix,_that.slipFooter,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String nameEn,  String nameGu,  String? ownerName,  String? phone,  String? address,  String? logoAttachmentId,  BillingMode defaultBillingMode,  bool isConfigured,  BusinessType? businessType,  String? gstin,  String? pan,  String? udyamNo,  String? email,  String? whatsapp,  String? city,  String? stateCode,  String? pinCode,  double? latitude,  double? longitude,  String? bankAccountName,  String? bankAccountNo,  String? bankIfsc,  String? bankName,  String? upiId,  String? challanPrefix,  String? slipFooter,  int createdAt,  int updatedAt)  $default,) {final _that = this;
switch (_that) {
case _BusinessProfileEntity():
return $default(_that.id,_that.nameEn,_that.nameGu,_that.ownerName,_that.phone,_that.address,_that.logoAttachmentId,_that.defaultBillingMode,_that.isConfigured,_that.businessType,_that.gstin,_that.pan,_that.udyamNo,_that.email,_that.whatsapp,_that.city,_that.stateCode,_that.pinCode,_that.latitude,_that.longitude,_that.bankAccountName,_that.bankAccountNo,_that.bankIfsc,_that.bankName,_that.upiId,_that.challanPrefix,_that.slipFooter,_that.createdAt,_that.updatedAt);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String nameEn,  String nameGu,  String? ownerName,  String? phone,  String? address,  String? logoAttachmentId,  BillingMode defaultBillingMode,  bool isConfigured,  BusinessType? businessType,  String? gstin,  String? pan,  String? udyamNo,  String? email,  String? whatsapp,  String? city,  String? stateCode,  String? pinCode,  double? latitude,  double? longitude,  String? bankAccountName,  String? bankAccountNo,  String? bankIfsc,  String? bankName,  String? upiId,  String? challanPrefix,  String? slipFooter,  int createdAt,  int updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _BusinessProfileEntity() when $default != null:
return $default(_that.id,_that.nameEn,_that.nameGu,_that.ownerName,_that.phone,_that.address,_that.logoAttachmentId,_that.defaultBillingMode,_that.isConfigured,_that.businessType,_that.gstin,_that.pan,_that.udyamNo,_that.email,_that.whatsapp,_that.city,_that.stateCode,_that.pinCode,_that.latitude,_that.longitude,_that.bankAccountName,_that.bankAccountNo,_that.bankIfsc,_that.bankName,_that.upiId,_that.challanPrefix,_that.slipFooter,_that.createdAt,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc


class _BusinessProfileEntity extends BusinessProfileEntity {
  const _BusinessProfileEntity({required this.id, required this.nameEn, required this.nameGu, this.ownerName, this.phone, this.address, this.logoAttachmentId, required this.defaultBillingMode, this.isConfigured = false, this.businessType, this.gstin, this.pan, this.udyamNo, this.email, this.whatsapp, this.city, this.stateCode, this.pinCode, this.latitude, this.longitude, this.bankAccountName, this.bankAccountNo, this.bankIfsc, this.bankName, this.upiId, this.challanPrefix, this.slipFooter, required this.createdAt, required this.updatedAt}): super._();
  

@override final  String id;
@override final  String nameEn;
/// Always equal to [nameEn] from schema v14; kept for sync and backups.
@override final  String nameGu;
@override final  String? ownerName;
@override final  String? phone;
@override final  String? address;
@override final  String? logoAttachmentId;
@override final  BillingMode defaultBillingMode;
@override@JsonKey() final  bool isConfigured;
@override final  BusinessType? businessType;
@override final  String? gstin;
@override final  String? pan;
@override final  String? udyamNo;
@override final  String? email;
@override final  String? whatsapp;
@override final  String? city;
@override final  String? stateCode;
@override final  String? pinCode;
@override final  double? latitude;
@override final  double? longitude;
@override final  String? bankAccountName;
@override final  String? bankAccountNo;
@override final  String? bankIfsc;
@override final  String? bankName;
@override final  String? upiId;
@override final  String? challanPrefix;
@override final  String? slipFooter;
@override final  int createdAt;
@override final  int updatedAt;

/// Create a copy of BusinessProfileEntity
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BusinessProfileEntityCopyWith<_BusinessProfileEntity> get copyWith => __$BusinessProfileEntityCopyWithImpl<_BusinessProfileEntity>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BusinessProfileEntity&&(identical(other.id, id) || other.id == id)&&(identical(other.nameEn, nameEn) || other.nameEn == nameEn)&&(identical(other.nameGu, nameGu) || other.nameGu == nameGu)&&(identical(other.ownerName, ownerName) || other.ownerName == ownerName)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.address, address) || other.address == address)&&(identical(other.logoAttachmentId, logoAttachmentId) || other.logoAttachmentId == logoAttachmentId)&&(identical(other.defaultBillingMode, defaultBillingMode) || other.defaultBillingMode == defaultBillingMode)&&(identical(other.isConfigured, isConfigured) || other.isConfigured == isConfigured)&&(identical(other.businessType, businessType) || other.businessType == businessType)&&(identical(other.gstin, gstin) || other.gstin == gstin)&&(identical(other.pan, pan) || other.pan == pan)&&(identical(other.udyamNo, udyamNo) || other.udyamNo == udyamNo)&&(identical(other.email, email) || other.email == email)&&(identical(other.whatsapp, whatsapp) || other.whatsapp == whatsapp)&&(identical(other.city, city) || other.city == city)&&(identical(other.stateCode, stateCode) || other.stateCode == stateCode)&&(identical(other.pinCode, pinCode) || other.pinCode == pinCode)&&(identical(other.latitude, latitude) || other.latitude == latitude)&&(identical(other.longitude, longitude) || other.longitude == longitude)&&(identical(other.bankAccountName, bankAccountName) || other.bankAccountName == bankAccountName)&&(identical(other.bankAccountNo, bankAccountNo) || other.bankAccountNo == bankAccountNo)&&(identical(other.bankIfsc, bankIfsc) || other.bankIfsc == bankIfsc)&&(identical(other.bankName, bankName) || other.bankName == bankName)&&(identical(other.upiId, upiId) || other.upiId == upiId)&&(identical(other.challanPrefix, challanPrefix) || other.challanPrefix == challanPrefix)&&(identical(other.slipFooter, slipFooter) || other.slipFooter == slipFooter)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,id,nameEn,nameGu,ownerName,phone,address,logoAttachmentId,defaultBillingMode,isConfigured,businessType,gstin,pan,udyamNo,email,whatsapp,city,stateCode,pinCode,latitude,longitude,bankAccountName,bankAccountNo,bankIfsc,bankName,upiId,challanPrefix,slipFooter,createdAt,updatedAt]);
}

@override
String toString() {
    return 'BusinessProfileEntity(id: $id, nameEn: $nameEn, nameGu: $nameGu, ownerName: $ownerName, phone: $phone, address: $address, logoAttachmentId: $logoAttachmentId, defaultBillingMode: $defaultBillingMode, isConfigured: $isConfigured, businessType: $businessType, gstin: $gstin, pan: $pan, udyamNo: $udyamNo, email: $email, whatsapp: $whatsapp, city: $city, stateCode: $stateCode, pinCode: $pinCode, latitude: $latitude, longitude: $longitude, bankAccountName: $bankAccountName, bankAccountNo: $bankAccountNo, bankIfsc: $bankIfsc, bankName: $bankName, upiId: $upiId, challanPrefix: $challanPrefix, slipFooter: $slipFooter, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$BusinessProfileEntityCopyWith<$Res> implements $BusinessProfileEntityCopyWith<$Res> {
  factory _$BusinessProfileEntityCopyWith(_BusinessProfileEntity value, $Res Function(_BusinessProfileEntity) _then) = __$BusinessProfileEntityCopyWithImpl;
@override @useResult
$Res call({
 String id, String nameEn, String nameGu, String? ownerName, String? phone, String? address, String? logoAttachmentId, BillingMode defaultBillingMode, bool isConfigured, BusinessType? businessType, String? gstin, String? pan, String? udyamNo, String? email, String? whatsapp, String? city, String? stateCode, String? pinCode, double? latitude, double? longitude, String? bankAccountName, String? bankAccountNo, String? bankIfsc, String? bankName, String? upiId, String? challanPrefix, String? slipFooter, int createdAt, int updatedAt
});




}
/// @nodoc
class __$BusinessProfileEntityCopyWithImpl<$Res>
    implements _$BusinessProfileEntityCopyWith<$Res> {
  __$BusinessProfileEntityCopyWithImpl(this._self, this._then);

  final _BusinessProfileEntity _self;
  final $Res Function(_BusinessProfileEntity) _then;

/// Create a copy of BusinessProfileEntity
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? nameEn = null,Object? nameGu = null,Object? ownerName = freezed,Object? phone = freezed,Object? address = freezed,Object? logoAttachmentId = freezed,Object? defaultBillingMode = null,Object? isConfigured = null,Object? businessType = freezed,Object? gstin = freezed,Object? pan = freezed,Object? udyamNo = freezed,Object? email = freezed,Object? whatsapp = freezed,Object? city = freezed,Object? stateCode = freezed,Object? pinCode = freezed,Object? latitude = freezed,Object? longitude = freezed,Object? bankAccountName = freezed,Object? bankAccountNo = freezed,Object? bankIfsc = freezed,Object? bankName = freezed,Object? upiId = freezed,Object? challanPrefix = freezed,Object? slipFooter = freezed,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(_BusinessProfileEntity(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,nameEn: null == nameEn ? _self.nameEn : nameEn // ignore: cast_nullable_to_non_nullable
as String,nameGu: null == nameGu ? _self.nameGu : nameGu // ignore: cast_nullable_to_non_nullable
as String,ownerName: freezed == ownerName ? _self.ownerName : ownerName // ignore: cast_nullable_to_non_nullable
as String?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,address: freezed == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String?,logoAttachmentId: freezed == logoAttachmentId ? _self.logoAttachmentId : logoAttachmentId // ignore: cast_nullable_to_non_nullable
as String?,defaultBillingMode: null == defaultBillingMode ? _self.defaultBillingMode : defaultBillingMode // ignore: cast_nullable_to_non_nullable
as BillingMode,isConfigured: null == isConfigured ? _self.isConfigured : isConfigured // ignore: cast_nullable_to_non_nullable
as bool,businessType: freezed == businessType ? _self.businessType : businessType // ignore: cast_nullable_to_non_nullable
as BusinessType?,gstin: freezed == gstin ? _self.gstin : gstin // ignore: cast_nullable_to_non_nullable
as String?,pan: freezed == pan ? _self.pan : pan // ignore: cast_nullable_to_non_nullable
as String?,udyamNo: freezed == udyamNo ? _self.udyamNo : udyamNo // ignore: cast_nullable_to_non_nullable
as String?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,whatsapp: freezed == whatsapp ? _self.whatsapp : whatsapp // ignore: cast_nullable_to_non_nullable
as String?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String?,stateCode: freezed == stateCode ? _self.stateCode : stateCode // ignore: cast_nullable_to_non_nullable
as String?,pinCode: freezed == pinCode ? _self.pinCode : pinCode // ignore: cast_nullable_to_non_nullable
as String?,latitude: freezed == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double?,longitude: freezed == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double?,bankAccountName: freezed == bankAccountName ? _self.bankAccountName : bankAccountName // ignore: cast_nullable_to_non_nullable
as String?,bankAccountNo: freezed == bankAccountNo ? _self.bankAccountNo : bankAccountNo // ignore: cast_nullable_to_non_nullable
as String?,bankIfsc: freezed == bankIfsc ? _self.bankIfsc : bankIfsc // ignore: cast_nullable_to_non_nullable
as String?,bankName: freezed == bankName ? _self.bankName : bankName // ignore: cast_nullable_to_non_nullable
as String?,upiId: freezed == upiId ? _self.upiId : upiId // ignore: cast_nullable_to_non_nullable
as String?,challanPrefix: freezed == challanPrefix ? _self.challanPrefix : challanPrefix // ignore: cast_nullable_to_non_nullable
as String?,slipFooter: freezed == slipFooter ? _self.slipFooter : slipFooter // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as int,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
