import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Turns what a user types into a full API base URL, or null if invalid.
///
/// Accepts a bare IP or host ("10.206.12.68", "10.206.12.68:8080"), or a
/// full URL. When no path is given, the XAMPP API folder is added, so
/// students only need the laptop IP shown by `ipconfig`.
String? normalizeServerAddress(String input) {
  var text = input.trim();
  if (text.isEmpty || text.contains(' ')) return null;
  if (!text.contains('://')) text = 'http://$text';
  final Uri uri;
  try {
    uri = Uri.parse(text);
  } on FormatException {
    return null;
  }
  if ((uri.scheme != 'http' && uri.scheme != 'https') || uri.host.isEmpty) {
    return null;
  }
  var path = uri.path;
  if (path.isEmpty || path == '/') path = '/$defaultApiFolder/';
  if (!path.endsWith('/')) path = '$path/';
  return Uri(
    scheme: uri.scheme,
    host: uri.host,
    port: uri.hasPort ? uri.port : null,
    path: path,
  ).toString();
}

const defaultApiFolder = 'intelligent_financial_copilot_api';

/// Short label for a server URL, e.g. "10.206.12.68" or "host:8080".
String serverLabel(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null || uri.host.isEmpty) return url;
  return uri.hasPort && uri.port != 80 && uri.port != 443
      ? '${uri.host}:${uri.port}'
      : uri.host;
}

/// Persists a user-chosen server address on the device.
abstract class ServerAddressStore {
  Future<String?> read();
  Future<void> write(String url);
  Future<void> clear();
}

class SecureServerAddressStore implements ServerAddressStore {
  static const _storage = FlutterSecureStorage();
  static const _key = 'ifc_api_base_url';
  @override
  Future<String?> read() => _storage.read(key: _key);
  @override
  Future<void> write(String url) => _storage.write(key: _key, value: url);
  @override
  Future<void> clear() => _storage.delete(key: _key);
}
