/// Non-web fallback: downloads are unsupported. Returns false.
bool downloadTextFile(
  String filename,
  String content, {
  String mimeType = 'text/csv',
}) => false;
