import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wifi_crk/models/wifi_models.dart';

class WifiDetailScreen extends StatelessWidget {
  final WifiConnectionResult result;

  const WifiDetailScreen({super.key, required this.result});

  String get _qrPayload {
    final type = result.password.isEmpty ? 'nopass' : 'WPA';
    return 'WIFI:T:$type;S:${result.network.ssid};P:${result.password};;';
  }

  Future<void> _showNativeAlert(BuildContext context, String message) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('WIFI CRK'),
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

  Future<void> _copyPayload(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: _qrPayload));
    if (!context.mounted) return;
    await _showNativeAlert(context, 'Payload QR disalin ke clipboard.');
  }

  Future<void> _sharePayload() async {
    await Share.share(_qrPayload);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(result.network.ssid)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('SSID: ${result.network.ssid}'),
                  const SizedBox(height: 4),
                  Text('Status: ${result.status}'),
                  if (result.probeDetail.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text('Uji TCP: ${result.probeDetail}'),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    result.password.isEmpty
                        ? 'Password sistem iOS: tidak tersedia'
                        : 'Password (dari QR): ${result.password}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  SelectableText(
                    'QR Payload: $_qrPayload',
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _copyPayload(context),
                          icon: const Icon(Icons.copy),
                          label: const Text('Salin'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _sharePayload,
                          icon: const Icon(Icons.share),
                          label: const Text('Bagikan'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
