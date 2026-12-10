import 'dart:io';

/// Opens [url] using the host desktop operating system's default browser.
Future<bool> openExternalUrl(String url) async {
  final trimmed = url.trim();
  if (trimmed.isEmpty) return false;

  try {
    if (Platform.isWindows) {
      await Process.run('cmd', ['/c', 'start', '', trimmed]);
      return true;
    }
    if (Platform.isMacOS) {
      await Process.run('open', [trimmed]);
      return true;
    }
    if (Platform.isLinux) {
      await Process.run('xdg-open', [trimmed]);
      return true;
    }
  } catch (_) {
    return false;
  }
  return false;
}
