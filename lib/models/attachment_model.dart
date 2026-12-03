/// A file attached to a lead or quotation (rows from GET /:id/attachments).
class AttachmentModel {
  final String id;
  final String fileName;
  final String fileType;
  final int fileSize;
  final DateTime? createdAt;
  final String? downloadUrl;

  AttachmentModel({
    required this.id,
    required this.fileName,
    required this.fileType,
    required this.fileSize,
    this.createdAt,
    this.downloadUrl,
  });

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
      downloadUrl: json['download_url']?.toString(),
    );
  }
}
