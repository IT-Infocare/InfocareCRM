/// A file attached to a lead or quotation (rows from GET /:id/attachments).
class AttachmentModel {
  final String id;
  final String fileName;
  final String fileType;
  final int fileSize;
  final DateTime? createdAt;
  final String? viewUrl;
  final String? downloadUrl;
  final DateTime fetchedAt;

  AttachmentModel({
    required this.id,
    required this.fileName,
    required this.fileType,
    required this.fileSize,
    this.createdAt,
    this.viewUrl,
    this.downloadUrl,
    DateTime? fetchedAt,
  }) : fetchedAt = fetchedAt ?? DateTime.now();

  bool get isUrlLikelyFresh =>
      DateTime.now().difference(fetchedAt) < const Duration(minutes: 50);

  factory AttachmentModel.fromJson(Map<String, dynamic> json) {
    final size = json['file_size'];
    return AttachmentModel(
      id: json['id']?.toString() ?? '',
      fileName: json['file_name']?.toString() ?? '',
      fileType: json['file_type']?.toString() ?? '',
      fileSize: size is num ? size.toInt() : int.tryParse('$size') ?? 0,
      createdAt: DateTime.tryParse(
        json['created_at']?.toString() ?? '',
      )?.toLocal(),
      viewUrl: json['view_url']?.toString(),
      downloadUrl: json['download_url']?.toString(),
      fetchedAt: DateTime.now(),
    );
  }
}
