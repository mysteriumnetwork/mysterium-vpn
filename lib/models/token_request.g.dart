// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'token_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Map<String, dynamic> _$TokenRequestToJson(_TokenRequest instance) => <String, dynamic>{
  'grant_type': grantTypeToJson(instance.grantType),
  'device_id': instance.deviceId,
  'client_id': instance.clientId,
  'refresh_token': instance.refreshToken,
  'code_verifier': instance.codeVerifier,
  'code': instance.code,
  'google_id_token': instance.googleIdToken,
  'authorization': authorizationToJson(instance.authorization),
};
