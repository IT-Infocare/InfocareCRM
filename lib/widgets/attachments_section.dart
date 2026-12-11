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

/// Attachments card for a lead or quotation: multi-file upload, list, open, download, delete.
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
    final result = await _c.pickAndUpload();
    if (result.cancelled) return;
    if (result.errors.isEmpty) {
      final count = result.uploadedCount;
      _toast(
        count == 1
            ? 'Attachment uploaded successfully'
            : '$count attachments uploaded successfully',
        error: false,
      );
    } else if (result.uploadedCount > 0) {
      _toast(
        'Uploaded ${result.uploadedCount} file(s), but ${result.errors.length} failed: ${result.errors.first}',
      );
    } else {
      _toast(result.errors.first);
    }
  }

  Future<void> _launchAttachment(
    AttachmentModel a, {
    required bool forceDownload,
  }) async {
    String? url = forceDownload
        ? (a.downloadUrl ?? a.viewUrl)
        : (a.viewUrl ?? a.downloadUrl);

    // If URL is missing or close to expiring, fetch a fresh signed URL first.
    if (url == null || url.isEmpty || !a.isUrlLikelyFresh) {
      final refreshed = await _c.refreshAttachmentUrl(a);
      url = forceDownload
          ? (refreshed?.downloadUrl ?? refreshed?.viewUrl ?? url)
          : (refreshed?.viewUrl ?? refreshed?.downloadUrl ?? url);
    }

    if (url == null || url.isEmpty) {
      _toast('File link unavailable. Refresh and try again.');
      return;
    }

    final ok = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
      webOnlyWindowName: '_blank',
    );
    if (!ok) _toast('Could not open "${a.fileName}"');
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

    return Material(
      color: AppTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppTheme.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Obx(() {
        final loading = _c.isLoading.value;
        final uploading = _c.isUploading.value;
        final progress = _c.uploadProgress.value;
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
                Expanded(
                  child: Text(
                    items.isEmpty
                        ? 'Attachments'
                        : 'Attachments (${items.length})',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (canUpload)
                  OutlinedButton.icon(
                    onPressed: uploading ? null : _upload,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryTeal,
                      side: const BorderSide(color: AppTheme.primaryTeal),
                    ),
                    icon: uploading
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.upload_file, size: 18),
                    label: Text(
                      uploading
                          ? (progress.isNotEmpty ? progress : 'Uploading...')
                          : 'Upload Files',
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Select one or multiple PDF, Office, CSV, TXT or image files up to 10 MB each.',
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
                  onTap: () => _launchAttachment(a, forceDownload: false),
                  leading: const Icon(
                    Icons.insert_drive_file_outlined,
                    color: AppTheme.primaryTeal,
                  ),
                  title: Text(
                    a.fileName,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.primaryTeal,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                  subtitle: Text(
                    '${_size(a.fileSize)}${a.createdAt != null ? '  -  ${AppDateUtils.formatDateTime(a.createdAt)}' : ''}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton.icon(
                        onPressed: () =>
                            _launchAttachment(a, forceDownload: false),
                        icon: const Icon(
                          Icons.open_in_new,
                          size: 16,
                          color: AppTheme.primaryTeal,
                        ),
                        label: const Text(
                          'Open',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primaryTeal,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () =>
                            _launchAttachment(a, forceDownload: true),
                        icon: const Icon(
                          Icons.download_outlined,
                          size: 16,
                          color: AppTheme.textPrimary,
                        ),
                        label: const Text(
                          'Download',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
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
      ),
    );
  }
}
