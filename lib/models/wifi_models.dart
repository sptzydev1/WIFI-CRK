import 'dart:convert';

class WifiTarget {
  final String ssid;
  final String bssid;
  final String gatewayIp;
  final String security;
  final String? password;
  final bool isHidden;
  final DateTime? connectedAt;

  const WifiTarget({
    required this.ssid,
    this.bssid = '-',
    required this.gatewayIp,
    this.security = 'WPA/WPA2',
    this.password,
    this.isHidden = false,
    this.connectedAt,
  });

  String get routerUrl => 'http://$gatewayIp';

  String get effectivePassword => password ?? '';

  String _escapeQr(String value) {
    return value
        .replaceAll('\\', '\\\\')
        .replaceAll(';', '\\;')
        .replaceAll(',', '\\,')
        .replaceAll(':', '\\:');
  }

  String toWifiQrPayload() {
    final upper = security.toUpperCase();
    final type = (upper.contains('OPEN') || upper == 'NOPASS')
        ? 'nopass'
        : (upper.contains('WEP') ? 'WEP' : 'WPA');
    final hiddenFlag = isHidden ? 'true' : 'false';
    return 'WIFI:T:$type;S:${_escapeQr(ssid)};P:${_escapeQr(effectivePassword)};H:$hiddenFlag;;';
  }

  WifiTarget copyWith({
    String? ssid,
    String? bssid,
    String? gatewayIp,
    String? security,
    String? password,
    bool? isHidden,
    DateTime? connectedAt,
  }) {
    return WifiTarget(
      ssid: ssid ?? this.ssid,
      bssid: bssid ?? this.bssid,
      gatewayIp: gatewayIp ?? this.gatewayIp,
      security: security ?? this.security,
      password: password ?? this.password,
      isHidden: isHidden ?? this.isHidden,
      connectedAt: connectedAt ?? this.connectedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'ssid': ssid,
        'bssid': bssid,
        'gatewayIp': gatewayIp,
        'security': security,
        'password': password,
        'isHidden': isHidden,
        'connectedAt': connectedAt?.toIso8601String(),
      };

  factory WifiTarget.fromMap(Map<String, dynamic> map) {
    final rawDate = map['connectedAt'] as String?;
    return WifiTarget(
      ssid: (map['ssid'] as String?) ?? 'Unknown',
      bssid: (map['bssid'] as String?) ?? '-',
      gatewayIp: (map['gatewayIp'] as String?) ?? '192.168.1.1',
      security: (map['security'] as String?) ?? 'WPA/WPA2',
      password: map['password'] as String?,
      isHidden: (map['isHidden'] as bool?) ?? false,
      connectedAt: rawDate != null ? DateTime.tryParse(rawDate) : null,
    );
  }

  String toJson() => jsonEncode(toMap());

  factory WifiTarget.fromJson(String source) =>
      WifiTarget.fromMap(jsonDecode(source) as Map<String, dynamic>);
}
