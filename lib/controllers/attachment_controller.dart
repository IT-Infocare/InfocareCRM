import 'package:file_picker/file_picker.dart';
import 'package:get/get.dart';
import '../models/attachment_model.dart';
import '../services/api_service.dart';
import '../services/attachment_service.dart';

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

  /// Opens the file picker and uploads the selection. Returns an error message or null.
  Future<String?> pickAndUpload() async {
    if (isUploading.value) return null;
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: AttachmentService.allowedExtensions,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    final file = result.files.first;
    final bytes = file.bytes;
    if (bytes == null) return 'Could not read the selected file';

    isUploading.value = true;
    try {
      final res = await _service.upload(
        parent,
        parentId,
        fileName: file.name,
        bytes: bytes,
      );
      if (res.success) {
        await load();
        return null;
      }
      return res.message ?? 'Upload failed';
    } finally {
      isUploading.value = false;
    }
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
