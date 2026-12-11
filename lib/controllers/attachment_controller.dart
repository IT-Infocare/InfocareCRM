import 'package:file_picker/file_picker.dart';
import 'package:get/get.dart';
import '../models/attachment_model.dart';
import '../services/api_service.dart';
import '../services/attachment_service.dart';

class MultiUploadResult {
  final int uploadedCount;
  final List<String> errors;

  const MultiUploadResult({
    required this.uploadedCount,
    required this.errors,
  });

  bool get cancelled => uploadedCount == 0 && errors.isEmpty;
}

/// Per-record attachments state. Create with `Get.put(..., tag: '<parent>-<id>')`.
class AttachmentController extends GetxController {
  final AttachmentParent parent;
  final String parentId;
  late final AttachmentService _service = AttachmentService(
    Get.find<ApiService>(),
  );

  AttachmentController(this.parent, this.parentId);

  final RxBool isLoading = true.obs;
  final RxBool isUploading = false.obs;
  final RxString uploadProgress = ''.obs;
  final RxString errorMessage = ''.obs;
  final RxList<AttachmentModel> attachments = <AttachmentModel>[].obs;
  final RxSet<String> deletingIds = <String>{}.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    errorMessage.value = '';
    final res = await _service.list(parent, parentId);
    if (res.success && res.data != null) {
      attachments.assignAll(res.data!);
    } else {
      errorMessage.value = res.message ?? 'Failed to load attachments';
    }
    isLoading.value = false;
  }

  /// Opens the file picker (multi-select enabled) and uploads all selected files.
  Future<MultiUploadResult> pickAndUpload() async {
    if (isUploading.value) {
      return const MultiUploadResult(uploadedCount: 0, errors: []);
    }
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: AttachmentService.allowedExtensions,
      allowMultiple: true,
      withData: true,
    );
    if (result == null || result.files.isEmpty) {
      return const MultiUploadResult(uploadedCount: 0, errors: []);
    }

    isUploading.value = true;
    int uploaded = 0;
    final errors = <String>[];
    final total = result.files.length;

    try {
      for (int i = 0; i < total; i++) {
        final file = result.files[i];
        uploadProgress.value = total > 1
            ? 'Uploading ${i + 1} of $total...'
            : 'Uploading...';
        final bytes = file.bytes;
        if (bytes == null) {
          errors.add('${file.name}: could not read file');
          continue;
        }
        final res = await _service.upload(
          parent,
          parentId,
          fileName: file.name,
          bytes: bytes,
        );
        if (res.success) {
          uploaded++;
        } else {
          errors.add('${file.name}: ${res.message ?? 'Upload failed'}');
        }
      }
      if (uploaded > 0) {
        await load();
      }
      return MultiUploadResult(uploadedCount: uploaded, errors: errors);
    } finally {
      uploadProgress.value = '';
      isUploading.value = false;
    }
  }

  /// Fetches a fresh signed URL from the backend (used when the cached signed URL is missing/expired).
  Future<AttachmentModel?> refreshAttachmentUrl(AttachmentModel a) async {
    final res = await _service.refreshUrl(parent, parentId, a.id);
    if (res.success && res.data != null) {
      final idx = attachments.indexWhere((x) => x.id == a.id);
      if (idx != -1) attachments[idx] = res.data!;
      return res.data;
    }
    return null;
  }

  Future<String?> delete(AttachmentModel a) async {
    if (deletingIds.contains(a.id)) return null;
    deletingIds.add(a.id);
    try {
      final res = await _service.delete(parent, parentId, a.id);
      if (res.success) {
        attachments.removeWhere((x) => x.id == a.id);
        return null;
      }
      return res.message ?? 'Failed to delete attachment';
    } finally {
      deletingIds.remove(a.id);
    }
  }
}
