// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'api_error_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ApiErrorModel _$ApiErrorModelFromJson(Map<String, dynamic> json) =>
    _ApiErrorModel(
      success: json['success'] as bool? ?? false,
      errorCode: json['code'] as String?,
      message: json['message'] as String?,
      errors:
          (json['errors'] as Map<String, dynamic>?)?.map(
            (k, e) => MapEntry(
              k,
              (e as List<dynamic>).map((e) => e as String).toList(),
            ),
          ) ??
          const {},
      timestamp: json['timestamp'] as String?,
    );

Map<String, dynamic> _$ApiErrorModelToJson(_ApiErrorModel instance) =>
    <String, dynamic>{
      'success': instance.success,
      'code': instance.errorCode,
      'message': instance.message,
      'errors': instance.errors,
      'timestamp': instance.timestamp,
    };
