import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';
import 'package:web/web.dart' as web;

/// Triggers a browser download of raw binary [bytes] (e.g. `.xlsx`, `.pdf`).
bool downloadBinaryFile(
  String filename,
  Uint8List bytes, {
  required String mimeType,
}) {
  final blob = web.Blob(
    <JSAny>[bytes.toJS].toJS,
    web.BlobPropertyBag(type: mimeType),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.document.createElement('a') as web.HTMLAnchorElement
    ..href = url
    ..download = filename
    ..style.display = 'none';
  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  web.URL.revokeObjectURL(url);
  return true;
}

/// Triggers a browser download of [content] (UTF-8 with BOM).
bool downloadTextFile(
  String filename,
  String content, {
  String mimeType = 'text/csv',
}) {
  final bytes = Uint8List.fromList(utf8.encode('\uFEFF$content'));
  return downloadBinaryFile(
    filename,
    bytes,
    mimeType: '$mimeType;charset=utf-8',
  );
}
