import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wifi_crk/models/wifi_models.dart';
import 'package:wifi_crk/services/wifi_password_generator.dart';

class WifiDetailScreen extends StatelessWidget {
  final WifiConnectionResult result;

  const WifiDetailScreen({super.key, required this.result});

  String get _qrPayload {
    final type = result.password.isEmpty ? 'nopass' : 'WPA';
    return 'WIFI:T:$type;S:${result.network.ssid};P:${result.password};;';
  }

  String get _formattedSummary {
    final pwd = result.password.isEmpty
        ? (result.candidatePasswords.isNotEmpty
            ? result.candidatePasswords.first
            : '12345678')
        : result.password;
    return WifiPasswordGenerator.formatEntry(result.network.ssid, pwd);
  }

  Future<void> _copyPayload(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: '$_formattedSummary\nQR: $_qrPayload'));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Detail & payload QR disalin.')),
    );
  }

  Future<void> _sharePayload() async {
    await Share.share('$_formattedSummary\n$_qrPayload');
  }

  @override
  Widget build(BuildContext context) {
    final candidates = result.candidatePasswords.isNotEmpty
        ? result.candidatePasswords
        : WifiPasswordGenerator.generateCandidates(result.network.ssid);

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
                  Text('Status: ${result.status}'),
                  if (result.probeDetail.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text('Uji Alamat: ${result.probeDetail}'),
                  ],
                  const SizedBox(height: 12),
                  SelectableText(_formattedSummary),
                  const SizedBox(height: 8),
                  SelectableText(
                    'QR Payload: $_qrPayload',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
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
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Kandidat Pola Lokal (SSID / Angka)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  ...candidates.take(12).map(
                        (pwd) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Text(
                            'SSID : ${result.network.ssid} | PASSWD : $pwd',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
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
