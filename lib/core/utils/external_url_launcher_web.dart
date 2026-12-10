import 'dart:js_interop';

@JS('window.open')
external void _windowOpen(String url, String target);

/// Opens [url] in a new browser tab on Flutter Web.
Future<bool> openExternalUrl(String url) async {
  final trimmed = url.trim();
  if (trimmed.isEmpty) return false;
  try {
    _windowOpen(trimmed, '_blank');
    return true;
  } catch (_) {
    return false;
  }
}
