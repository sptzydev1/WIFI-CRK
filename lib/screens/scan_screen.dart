import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../models/wifi_target.dart';
import '../services/permission_service.dart';

class ScanScreen extends StatefulWidget {
  final bool cameraGranted;
  final VoidCallback onRequestCamera;
  final VoidCallback onOpenSettings;
  final void Function(WifiTarget parsedTarget) onParsed;

  const ScanScreen({
    super.key,
    required this.cameraGranted,
    required this.onRequestCamera,
    required this.onOpenSettings,
    required this.onParsed,
  });

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  bool _handled = false;

  WifiTarget? _parseWifiQr(String raw) {
    if (!raw.startsWith('WIFI:')) return null;
    String ssid = 'QR Wi-Fi';
    String security = 'WPA/WPA2';
    String? password;
    bool hidden = false;

    for (final part in raw.substring(5).split(';')) {
      if (part.startsWith('S:')) ssid = part.substring(2);
      if (part.startsWith('T:')) security = part.substring(2);
      if (part.startsWith('P:')) password = part.substring(2);
      if (part.startsWith('H:')) {
        hidden = part.substring(2).toLowerCase() == 'true';
      }
    }

    return WifiTarget(
      ssid: ssid,
      gatewayIp: '192.168.1.1',
      security: security.isEmpty ? 'OPEN' : security,
      password: password,
      isHidden: hidden,
      connectedAt: DateTime.now(),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.cameraGranted) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.no_photography, size: 48),
              const SizedBox(height: 12),
              const Text('Izin Kamera belum aktif untuk scan QR Wi-Fi.'),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: widget.onRequestCamera,
                child: const Text('Minta Izin Kamera'),
              ),
              TextButton(
                onPressed: widget.onOpenSettings,
                child: const Text('Buka Pengaturan Aplikasi'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: MobileScanner(
            onDetect: (capture) {
              if (_handled) return;
              for (final barcode in capture.barcodes) {
                final raw = barcode.rawValue;
                if (raw == null) continue;
                final parsed = _parseWifiQr(raw);
                if (parsed != null) {
                  _handled = true;
                  widget.onParsed(parsed);
                  break;
                }
              }
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text('Arahkan kamera ke QR WIFI:S:...;T:...;P:...'),
              ),
              TextButton(
                onPressed: () => setState(() => _handled = false),
                child: const Text('Scan Ulang'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
