import 'package:dio/dio.dart';

import 'api_exception.dart';

enum UploadPurpose { avatar, vehiclePhoto, document }

extension on UploadPurpose {
  String get wire => switch (this) {
        UploadPurpose.avatar => 'avatar',
        UploadPurpose.vehiclePhoto => 'vehicle_photo',
        UploadPurpose.document => 'document',
      };
}

/// presign → прямой multipart POST в S3 → file_key для привязки к сущности.
abstract interface class FileUploader {
  Future<String> upload(String filePath, UploadPurpose purpose);
}

class S3FileUploader implements FileUploader {
  S3FileUploader({required this.api, Dio? storageClient}) : storage = storageClient ?? Dio();

  final Dio api;

  /// Без auth-интерцептора: в S3 нельзя слать наш Bearer-токен.
  final Dio storage;

  static String contentTypeFor(String path) {
    final ext = path.split('.').last.toLowerCase();
    return switch (ext) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'pdf' => 'application/pdf',
      _ => 'image/jpeg',
    };
  }

  @override
  Future<String> upload(String filePath, UploadPurpose purpose) => guardApi(() async {
        final contentType = contentTypeFor(filePath);
        final presign = await api.post<Map<String, dynamic>>('/uploads/presign', data: {
          'purpose': purpose.wire,
          'content_type': contentType,
        });
        final body = presign.data!;
        final upload = body['upload'] as Map<String, dynamic>;
        final fields = Map<String, dynamic>.from(upload['fields'] as Map);
        final form = FormData.fromMap({
          ...fields,
          // file — строго последним полем, иначе S3 отклонит POST
          'file': await MultipartFile.fromFile(filePath, contentType: DioMediaType.parse(contentType)),
        });
        await storage.post<void>(upload['url'] as String, data: form);
        return body['file_key'] as String;
      });
}
