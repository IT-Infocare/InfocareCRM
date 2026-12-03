// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:convert';
// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;

/// Triggers a browser download of [content] (UTF-8 with BOM for Excel).
bool downloadTextFile(
  String filename,
  String content, {
  String mimeType = 'text/csv',
}) {
  final bytes = utf8.encode('﻿$content');
  final blob = html.Blob([bytes], '$mimeType;charset=utf-8');
  final url = html.Url.createObjectUrlFromBlob(blob);
  final a = html.AnchorElement(href: url)..download = filename;
  html.document.body?.append(a);
  a.click();
  a.remove();
  html.Url.revokeObjectUrl(url);
  return true;
}
