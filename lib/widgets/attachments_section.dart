import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_theme.dart';
import '../controllers/attachment_controller.dart';
import '../controllers/auth_controller.dart';
import '../models/attachment_model.dart';
import '../services/attachment_service.dart';
import '../utils/date_utils.dart';
import '../utils/permission_utils.dart';
import 'confirmation_dialog.dart';

/// Attachments card for a lead or quotation: upload, list, download, delete.
class AttachmentsSection extends StatefulWidget {
  final AttachmentParent parent;
  final String parentId;

  const AttachmentsSection({
    super.key,
    required this.parent,
    required this.parentId,
  });

  @override
  State<AttachmentsSection> createState() => _AttachmentsSectionState();
}

class _AttachmentsSectionState extends State<AttachmentsSection> {
  late final String _tag = '${widget.parent.name}-${widget.parentId}';
  late final AttachmentController _c;

  @override
  void initState() {
    super.initState();
    _c = Get.put(
      AttachmentController(widget.parent, widget.parentId),
      tag: _tag,
    );
  }

  @override
  void dispose() {
    Get.delete<AttachmentController>(tag: _tag);
    super.dispose();
  }

  void _toast(String msg, {bool error = true}) {
    Get.snackbar(error ? 'Error' : 'Success', msg);
  }

  Future<void> _upload() async {
    final err = await _c.pickAndUpload();
    if (err != null) {
      _toast(err);
    } else if (!_c.isUploading.value) {
      // pickAndUpload returns null for cancel too; success is reflected in the list.
    }
  }

  Future<void> _download(AttachmentModel a) async {
    final url = a.downloadUrl;
    if (url == null || url.isEmpty) {
      _toast('Download link unavailable. Refresh and try again.');
      return;
    }
    final ok = await launchUrl(Uri.parse(url), webOnlyWindowName: '_blank');
    if (!ok) _toast('Could not open the file');
  }

  Future<void> _confirmDelete(AttachmentModel a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => ConfirmationDialog(
        title: 'Delete attachment',
        message: 'Delete "${a.fileName}"? This cannot be undone.',
        confirmLabel: 'Delete',
        confirmColor: Colors.redAccent,
      ),
    );
    if (ok != true) return;
    final err = await _c.delete(a);
    if (err != null) _toast(err);
  }

  static String _size(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthController.to.currentUser.value;
    final canUpload = PermissionUtils.canUploadAttachments(user);
    final canDelete = PermissionUtils.canDeleteAttachments(user);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Obx(() {
        final loading = _c.isLoading.value;
        final uploading = _c.isUploading.value;
        final error = _c.errorMessage.value;
        final items = _c.attachments.toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.attach_file,
                  size: 20,
                  color: AppTheme.primaryTeal,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Attachments',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                if (canUpload)
                  OutlinedButton.icon(
                    onPressed: uploading ? null : _upload,
                    icon: uploading
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.upload_file, size: 18),
                    label: Text(uploading ? 'Uploading...' : 'Upload'),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'PDF, Office, CSV, TXT or image files up to 10 MB.',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 12),
            if (loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (error.isNotEmpty)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      error,
                      style: const TextStyle(color: Colors.redAccent),
                    ),
                  ),
                  TextButton(onPressed: _c.load, child: const Text('Retry')),
                ],
              )
            else if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'No attachments yet.',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              )
            else
              ...items.map((a) {
                final deleting = _c.deletingIds.contains(a.id);
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.insert_drive_file_outlined),
                  title: Text(a.fileName, overflow: TextOverflow.ellipsis),
                  subtitle: Text(
                    '${_size(a.fileSize)}${a.createdAt != null ? '  -  ${AppDateUtils.formatDateTime(a.createdAt)}' : ''}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Download',
                        icon: const Icon(Icons.download_outlined, size: 20),
                        onPressed: () => _download(a),
                      ),
                      if (canDelete)
                        deleting
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              )
                            : IconButton(
                                tooltip: 'Delete',
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 20,
                                  color: Colors.redAccent,
                                ),
                                onPressed: () => _confirmDelete(a),
                              ),
                    ],
                  ),
                );
              }),
          ],
        );
      }),
    );
  }
}
