class WifiNetwork {
  final String ssid;
  final int signalDbm;
  final String security;
  final bool isSecured;

  const WifiNetwork({
    required this.ssid,
    required this.signalDbm,
    required this.security,
    this.isSecured = true,
  });

  String get normalizedBase {
    final lower = ssid.toLowerCase();
    if (lower.endsWith('wifi')) {
      return lower.substring(0, lower.length - 4);
    }
    return lower;
  }
}

class WifiConnectionResult {
  final WifiNetwork network;
  final String status;
  final String password;

  const WifiConnectionResult({
    required this.network,
    required this.status,
    required this.password,
  });
}
