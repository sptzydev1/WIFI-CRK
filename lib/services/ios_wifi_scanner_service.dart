import 'package:flutter/services.dart';

class WifiProbeReport {
  final bool reachable;
  final String detail;

  const WifiProbeReport({required this.reachable, required this.detail});
}

class NetworkPermissionState {
  final bool locationGranted;
  final bool wifiInterfaceActive;
  final bool internetReachable;

  const NetworkPermissionState({
    required this.locationGranted,
    required this.wifiInterfaceActive,
    required this.internetReachable,
  });
}

class IosWifiScannerService {
  static const MethodChannel _channel = MethodChannel('wifi_crk/ios_wifi');

  Future<bool> requestLocationPermission() async {
    try {
      final res = await _channel.invokeMethod<bool>('requestLocationPermission');
      return res ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return true;
    }
  }

  Future<String?> getCurrentSsid() async {
    try {
      final ssid = await _channel.invokeMethod<String>('getCurrentSsid');
      final trimmed = ssid?.trim();
      return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<NetworkPermissionState> checkNetworkStatus({
    required bool locationGranted,
  }) async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('checkNetworkStatus');
      return NetworkPermissionState(
        locationGranted: locationGranted,
        wifiInterfaceActive: raw?['wifi'] == true,
        internetReachable: raw?['internet'] == true,
      );
    } on PlatformException {
      return NetworkPermissionState(
        locationGranted: locationGranted,
        wifiInterfaceActive: false,
        internetReachable: false,
      );
    } on MissingPluginException {
      return NetworkPermissionState(
        locationGranted: locationGranted,
        wifiInterfaceActive: true,
        internetReachable: true,
      );
    }
  }

  Future<WifiProbeReport> probeWifiAddress({
    required String rawAddress,
  }) async {
    final cleaned = rawAddress
        .replaceFirst(RegExp(r'^https?://', caseSensitive: false), '')
        .split('/')
        .first
        .trim();

    if (cleaned.isEmpty) {
      return const WifiProbeReport(reachable: false, detail: 'Alamat kosong');
    }

    String host = cleaned;
    int port = 80;
    if (cleaned.contains(':') && !cleaned.startsWith('[')) {
      final parts = cleaned.split(':');
      host = parts.first.trim();
      port = int.tryParse(parts.last.trim()) ?? 80;
    }

    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('probeAddress', {
        'host': host,
        'port': port,
      });
      return WifiProbeReport(
        reachable: res?['ok'] == true,
        detail: (res?['detail'] as String?) ?? 'Tidak ada respons',
      );
    } on PlatformException catch (e) {
      return WifiProbeReport(reachable: false, detail: e.message ?? 'PlatformException');
    } on MissingPluginException {
      return const WifiProbeReport(reachable: false, detail: 'Channel native tidak tersedia');
    }
  }

  Future<bool> connectToWifi({
    required String ssid,
    required String password,
  }) async {
    try {
      final res = await _channel.invokeMethod<bool>('connectToWifi', {
        'ssid': ssid,
        'password': password,
      });
      return res ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
