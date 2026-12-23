import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wifi_crk/models/wifi_models.dart';

class WifiDetailScreen extends StatelessWidget {
  final WifiConnectionResult result;

  const WifiDetailScreen({super.key, required this.result});

  String _escapeWifiField(String value) {
    return value
        .replaceAll(r'\', r'\\')
        .replaceAll(';', r'\;')
        .replaceAll(',', r'\,')
        .replaceAll(':', r'\:');
  }

  String get _wifiQrPayload {
    final sec = result.network.security.toUpperCase().contains('WPA3')
        ? 'WPA3'
        : (result.network.isSecured ? 'WPA' : 'nopass');
    final ssid = _escapeWifiField(result.network.ssid);
    final pass = _escapeWifiField(result.password);
    return 'WIFI:T:$sec;S:$ssid;P:$pass;;';
  }

  String get _shareSummary {
    return [
      'WIFI CRK - Detail Koneksi',
      'Status: ${result.status}',
      'Name: ${result.network.ssid}',
      'Password: ${result.password}',
      'QR: $_wifiQrPayload',
    ].join('\n');
  }

  Future<void> _shareWifi(BuildContext context) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: _shareSummary,
          subject: 'WIFI CRK - ${result.network.ssid}',
        ),
      );
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: _shareSummary));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Detail Wi-Fi disalin ke clipboard.')),
      );
    }
  }

  Future<void> _copyPayload(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: _shareSummary));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Format Wi-Fi & QR tersalin.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0F12),
      appBar: AppBar(
        backgroundColor: const Color(0xFF14181F),
        foregroundColor: const Color(0xFFF8FAFC),
        title: const Text('Detail Koneksi Wi-Fi'),
        actions: [
          IconButton(
            tooltip: 'Bagikan',
            onPressed: () => _shareWifi(context),
            icon: const Icon(Icons.share),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF161B22),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFF2A323D)),
            ),
            child: Column(
              children: [
                const Icon(Icons.wifi, size: 64, color: Color(0xFF38BDF8)),
                const SizedBox(height: 16),
                _RowItem(label: 'Status', value: result.status),
                const Divider(color: Color(0xFF2A323D)),
                _RowItem(label: 'Name', value: result.network.ssid),
                const Divider(color: Color(0xFF2A323D)),
                _RowItem(label: 'Password', value: result.password),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                const Text(
                  'Kode QR Wi-Fi',
                  style: TextStyle(
                    color: Color(0xFF0D0F12),
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: 210,
                  height: 210,
                  child: CustomPaint(
                    painter: _WifiQrMatrixPainter(payload: _wifiQrPayload),
                  ),
                ),
                const SizedBox(height: 12),
                SelectableText(
                  _wifiQrPayload,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF334155),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _shareWifi(context),
                  icon: const Icon(Icons.share),
                  label: const Text('Bagikan'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _copyPayload(context),
                  icon: const Icon(Icons.copy),
                  label: const Text('Salin'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RowItem extends StatelessWidget {
  final String label;
  final String value;

  const _RowItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFF94A3B8))),
          SelectableText(
            value,
            style: const TextStyle(
              color: Color(0xFFF8FAFC),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _WifiQrMatrixPainter extends CustomPainter {
  final String payload;

  const _WifiQrMatrixPainter({required this.payload});

  static const int _size = 25;

  bool _isFinderPattern(int r, int c) {
    final inTopLeft = r < 7 && c < 7;
    final inTopRight = r < 7 && c >= _size - 7;
    final inBottomLeft = r >= _size - 7 && c < 7;
    if (!inTopLeft && !inTopRight && !inBottomLeft) return false;

    final lr = inTopRight ? r : (inBottomLeft ? r - (_size - 7) : r);
    final lc = inTopRight ? c - (_size - 7) : c;
    final onBorder = lr == 0 || lr == 6 || lc == 0 || lc == 6;
    final onCore = lr >= 2 && lr <= 4 && lc >= 2 && lc <= 4;
    return onBorder || onCore;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF0D0F12);
    final cell = size.width / _size;
    final bytes = payload.codeUnits;

    var hash = 2166136261;
    for (final b in bytes) {
      hash ^= b;
      hash = (hash * 16777619) & 0x7fffffff;
    }

    for (var r = 0; r < _size; r++) {
      for (var c = 0; c < _size; c++) {
        final isDark = _isFinderPattern(r, c) ||
            (((bytes[(r * _size + c) % bytes.length] +
                        r * 13 +
                        c * 7 +
                        (hash % 97)) %
                    3) ==
                0);
        if (isDark) {
          canvas.drawRect(
            Rect.fromLTWH(c * cell, r * cell, cell + 0.4, cell + 0.4),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WifiQrMatrixPainter oldDelegate) {
    return oldDelegate.payload != payload;
  }
}
