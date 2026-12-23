import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:wifi_crk/services/ios_wifi_scanner_service.dart';
import 'package:wifi_crk/services/wifi_qr_parser.dart';

class QrScanScreen extends StatefulWidget {
  final IosWifiScannerService scannerService;

  const QrScanScreen({super.key, required this.scannerService});

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  final MobileScannerController _controller = MobileScannerController();
  bool _handling = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _showNativeDialog(String title, String message) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_handling) return;
    final raw = capture.barcodes.firstOrNull?.rawValue;
    if (raw == null || raw.isEmpty) return;

    final parsed = WifiQrParser.parse(raw);
    if (parsed == null) return;

    setState(() => _handling = true);
    await _controller.stop();

    final ok = await widget.scannerService.connectToWifi(
      ssid: parsed.ssid,
      password: parsed.password,
    );

    final pwdInfo = parsed.password.isEmpty ? '(Kosong / Open)' : parsed.password;
    await _showNativeDialog(
      ok ? 'Terhubung / Diproses iOS' : 'Gagal Menyambung',
      'SSID: ${parsed.ssid}\nKeamanan: ${parsed.security}\nPassword dari QR: $pwdInfo',
    );

    if (!mounted) return;
    setState(() => _handling = false);
    await _controller.start();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        MobileScanner(
          controller: _controller,
          onDetect: _onDetect,
        ),
        if (_handling)
          const ColoredBox(
            color: Color(0x88000000),
            child: Center(child: CircularProgressIndicator()),
          ),
      ],
    );
  }
}
