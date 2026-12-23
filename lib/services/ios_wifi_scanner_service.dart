import 'package:flutter/services.dart';
import 'package:wifi_crk/models/wifi_models.dart';

class IosWifiScannerService {
  static const MethodChannel _channel = MethodChannel('wifi_crk/ios_wifi');

  Future<bool> requestWifiPermission() async => true;

  Future<bool> testCandidatePassword(WifiNetwork network, String candidate) async {
    final expected = '${network.normalizedBase}123';
    return candidate == expected;
  }

  Future<bool> openWifiSettings() async {
    try {
      final res = await _channel.invokeMethod<bool>('openWifiSettings');
      return res ?? false;
    } on PlatformException {
      return false;
    }
  }
}
