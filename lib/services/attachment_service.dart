import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../config/api_endpoints.dart';
import '../models/api_response.dart';
import '../models/attachment_model.dart';
import 'api_service.dart';

/// Which parent record attachments belong to.
enum AttachmentParent { lead, quotation }

/// Attachments for leads and quotations via the backend's presigned-upload flow.
/// The browser PUTs bytes straight to the (opaque) signed URL; no storage keys are held here.
class AttachmentService {
  static const int maxBytes = 10 * 1024 * 1024;
  static const List<String> allowedExtensions = [
    'pdf',
    'doc',
    'docx',
    'xls',
    'xlsx',
    'ppt',
    'pptx',
    'csv',
    'txt',
    'jpg',
    'jpeg',
    'png',
    'webp',
    'heic',
  ];

  static const Map<String, String> _mime = {
    'pdf': 'application/pdf',
    'doc': 'application/msword',
    'docx':
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'xls': 'application/vnd.ms-excel',
    'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'ppt': 'application/vnd.ms-powerpoint',
    'pptx':
        'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    'csv': 'text/csv',
    'txt': 'text/plain',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
    'heic': 'image/heic',
  };

  final ApiService _api;
  // Plain client: no base URL and no auth interceptors (signed URL carries its own auth).
  final Dio _uploadDio;

  AttachmentService(this._api, {Dio? uploadDio})
    : _uploadDio = uploadDio ?? Dio();

  static String extensionOf(String name) {
    final i = name.lastIndexOf('.');
    return i < 0 ? '' : name.substring(i + 1).toLowerCase();
  }

  static String mimeFor(String name) =>
      _mime[extensionOf(name)] ?? 'application/octet-stream';

  /// Returns an error message, or null if the file is acceptable.
  static String? validate(String name, int size) {
    if (!allowedExtensions.contains(extensionOf(name))) {
      return 'File type not allowed. Allowed: ${allowedExtensions.join(', ')}';
    }
    if (size <= 0) return 'File is empty';
    if (size > maxBytes) return 'File exceeds the 10 MB limit';
    return null;
  }

  String _list(AttachmentParent p, String id) => p == AttachmentParent.lead
      ? ApiEndpoints.leadAttachments(id)
      : ApiEndpoints.quotationAttachments(id);
  String _presign(AttachmentParent p, String id) => p == AttachmentParent.lead
      ? ApiEndpoints.leadAttachmentsPresign(id)
      : ApiEndpoints.quotationAttachmentsPresign(id);
  String _detail(AttachmentParent p, String id, String attId) =>
      p == AttachmentParent.lead
      ? ApiEndpoints.leadAttachmentDetail(id, attId)
      : ApiEndpoints.quotationAttachmentDetail(id, attId);

  Future<ApiResponse<List<AttachmentModel>>> list(
    AttachmentParent p,
    String id,
  ) {
    return _api.get<List<AttachmentModel>>(
      _list(p, id),
      fromJson: (json) => (json as List<dynamic>)
          .map((e) => AttachmentModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<ApiResponse<AttachmentModel>> upload(
    AttachmentParent p,
    String id, {
    required String fileName,
    required List<int> bytes,
  }) async {
    final error = validate(fileName, bytes.length);
    if (error != null) return ApiResponse(success: false, message: error);
    final fileType = mimeFor(fileName);

    final presign = await _api.post<Map<String, dynamic>>(
      _presign(p, id),
      data: {
        'file_name': fileName,
        'file_type': fileType,
        'file_size': bytes.length,
      },
      fromJson: (json) => json as Map<String, dynamic>,
    );
    if (!presign.success || presign.data == null) {
      return ApiResponse(
        success: false,
        message: presign.message ?? 'Could not start upload',
      );
    }
    final uploadUrl = presign.data!['upload_url']?.toString();
    final storagePath = presign.data!['storage_path']?.toString();
    if (uploadUrl == null || storagePath == null) {
      return ApiResponse(
        success: false,
        message: 'Invalid upload instructions from server',
      );
    }

    try {
      await _uploadDio.put(
        uploadUrl,
        data: Uint8List.fromList(bytes),
        options: Options(
          headers: {'Content-Type': fileType},
          sendTimeout: const Duration(minutes: 2),
        ),
      );
    } on DioException catch (e) {
      return ApiResponse(
        success: false,
        message:
            'File upload failed (${e.response?.statusCode ?? 'network error'})',
      );
    } catch (_) {
      return ApiResponse(success: false, message: 'File upload failed');
    }

    return _api.post<AttachmentModel>(
      _list(p, id),
      data: {
        'file_name': presign.data!['file_name']?.toString() ?? fileName,
        'file_type': fileType,
        'file_size': bytes.length,
        'storage_path': storagePath,
      },
      fromJson: (json) =>
          AttachmentModel.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<AttachmentModel>> refreshUrl(
    AttachmentParent p,
    String id,
    String attachmentId,
  ) {
    return _api.get<AttachmentModel>(
      '${_detail(p, id, attachmentId)}/url',
      fromJson: (json) =>
          AttachmentModel.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<dynamic>> delete(
    AttachmentParent p,
    String id,
    String attachmentId,
  ) {
    return _api.delete<dynamic>(_detail(p, id, attachmentId));
  }
}
