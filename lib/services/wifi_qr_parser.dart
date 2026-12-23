class ParsedWifiQr {
  final String ssid;
  final String password;
  final String security;

  const ParsedWifiQr({
    required this.ssid,
    required this.password,
    required this.security,
  });
}

class WifiQrParser {
  static ParsedWifiQr? parse(String raw) {
    final trimmed = raw.trim();
    if (!trimmed.toUpperCase().startsWith('WIFI:')) return null;

    String ssid = '';
    String password = '';
    String security = 'WPA';

    final body = trimmed.substring(5);
    for (final part in body.split(';')) {
      if (part.startsWith('T:')) {
        security = part.substring(2).trim();
      } else if (part.startsWith('S:')) {
        ssid = _unescape(part.substring(2));
      } else if (part.startsWith('P:')) {
        password = _unescape(part.substring(2));
      }
    }

    if (ssid.isEmpty) return null;
    return ParsedWifiQr(ssid: ssid, password: password, security: security);
  }

  static String _unescape(String input) => input
      .replaceAll(r'\;', ';')
      .replaceAll(r'\:', ':')
      .replaceAll(r'\\', r'\');
}
