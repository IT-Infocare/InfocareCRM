import 'dart:typed_data';

/// Non-web fallback: downloads are unsupported. Returns false.
bool downloadBinaryFile(
  String filename,
  Uint8List bytes, {
  required String mimeType,
}) => false;

/// Non-web fallback: downloads are unsupported. Returns false.
bool downloadTextFile(
  String filename,
  String content, {
  String mimeType = 'text/csv',
}) => false;
