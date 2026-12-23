class WifiNetwork {
  final String ssid;
  final int signalDbm;
  final String security;
  final bool isSecured;

  const WifiNetwork({
    required this.ssid,
    required this.signalDbm,
    required this.security,
    required this.isSecured,
  });

  String get normalizedBase =>
      ssid.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
}

class WifiConnectionResult {
  final WifiNetwork network;
  final String status;
  final String password;
  final String probeDetail;
  final List<String> candidatePasswords;

  const WifiConnectionResult({
    required this.network,
    required this.status,
    required this.password,
    this.probeDetail = '',
    this.candidatePasswords = const [],
  });
}
