import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../models/wifi_target.dart';

class WifiProfileSheet extends StatefulWidget {
  final WifiTarget target;
  final void Function(WifiTarget updatedTarget) onSave;

  const WifiProfileSheet({
    super.key,
    required this.target,
    required this.onSave,
  });

  @override
  State<WifiProfileSheet> createState() => _WifiProfileSheetState();
}

class _WifiProfileSheetState extends State<WifiProfileSheet> {
  late final TextEditingController _passwordCtrl;
  late String _security;
  late bool _isHidden;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _passwordCtrl = TextEditingController(text: widget.target.password ?? '');
    _security = widget.target.security;
    _isHidden = widget.target.isHidden;
  }

  @override
  void dispose() {
    _passwordCtrl.dispose();
    super.dispose();
  }

  WifiTarget _buildDraft() {
    return widget.target.copyWith(
      password: _passwordCtrl.text.trim(),
      security: _security,
      isHidden: _isHidden,
      connectedAt: widget.target.connectedAt ?? DateTime.now(),
    );
  }

  Future<void> _copy(String label, String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label disalin ke clipboard')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final draft = _buildDraft();
    final qrData = draft.toWifiQrPayload();

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.qr_code_2, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        draft.ssid,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        'Profil Lengkap & Kode QR Wi-Fi',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Center(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: QrImageView(
                  data: qrData,
                  version: QrVersions.auto,
                  size: 210,
                  backgroundColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 12),
            SelectableText(
              qrData,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            _infoRow('BSSID', draft.bssid),
            _infoRow('Gateway', draft.gatewayIp),
            _infoRow('Router URL', draft.routerUrl),
            if (draft.connectedAt != null)
              _infoRow('Terhubung', draft.connectedAt!.toLocal().toString()),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: ['WPA/WPA2', 'WPA2', 'WPA3', 'WEP', 'OPEN'].contains(_security)
                  ? _security
                  : 'WPA/WPA2',
              decoration: const InputDecoration(
                labelText: 'Tipe Keamanan',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'WPA/WPA2', child: Text('WPA/WPA2')),
                DropdownMenuItem(value: 'WPA2', child: Text('WPA2')),
                DropdownMenuItem(value: 'WPA3', child: Text('WPA3')),
                DropdownMenuItem(value: 'WEP', child: Text('WEP')),
                DropdownMenuItem(value: 'OPEN', child: Text('OPEN')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _security = v);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passwordCtrl,
              obscureText: _obscurePassword,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Password Wi-Fi',
                border: const OutlineInputBorder(),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy),
                      onPressed: () => _copy('Password', _passwordCtrl.text),
                    ),
                  ],
                ),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Hidden SSID (H:true)'),
              value: _isHidden,
              onChanged: (v) => setState(() => _isHidden = v),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      widget.onSave(_buildDraft());
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.bookmark_add),
                    label: const Text('Simpan Profil'),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _copy('Payload QR', qrData),
                  icon: const Icon(Icons.qr_code),
                  label: const Text('Copy QR'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
