import 'dart:async';
import 'package:wifi_scan/wifi_scan.dart';

class WifiScannerService {
  static Future<String?> checkCanScan() async {
    final canStart = await WiFiScan.instance.canStartScan(askPermissions: true);
    switch (canStart) {
      case CanStartScan.yes:
        return null;
      case CanStartScan.notSupported:
        return 'Perangkat tidak mendukung scan Wi-Fi.';
      case CanStartScan.noLocationPermissionRequired:
      case CanStartScan.noLocationPermissionDenied:
      case CanStartScan.noLocationPermissionUpgradeAccuracy:
        return 'Izinkan akses Lokasi presisi agar scan Wi-Fi aktif.';
      case CanStartScan.noLocationServiceDisabled:
        return 'Aktifkan GPS / Layanan Lokasi di HP.';
      case CanStartScan.failed:
        return 'Gagal memeriksa status scan Wi-Fi.';
    }
  }

  static Future<bool> triggerScan() async {
    final can = await WiFiScan.instance.canStartScan(askPermissions: false);
    if (can != CanStartScan.yes) return false;
    return WiFiScan.instance.startScan();
  }

  static Stream<List<WiFiAccessPoint>> resultsStream() {
    return WiFiScan.instance.onScannedResultsAvailable;
  }

  static Future<List<WiFiAccessPoint>> getLatestResults() async {
    final canGet =
        await WiFiScan.instance.canGetScannedResults(askPermissions: false);
    if (canGet != CanGetScannedResults.yes) return [];
    final list = await WiFiScan.instance.getScannedResults();
    list.sort((a, b) => b.level.compareTo(a.level));
    return list;
  }

  static String parseSecurity(String capabilities) {
    final cap = capabilities.toUpperCase();
    if (cap.contains('WPA3')) return 'WPA3';
    if (cap.contains('WPA2')) return 'WPA2';
    if (cap.contains('WPA')) return 'WPA';
    if (cap.contains('WEP')) return 'WEP';
    return 'OPEN';
  }
}
