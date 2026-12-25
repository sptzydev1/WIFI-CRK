import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wifi_scan/wifi_scan.dart';
import '../models/wifi_target.dart';
import '../services/password_candidates.dart';
import '../services/permission_service.dart';
import '../services/wifi_scanner_service.dart';
import '../widgets/router_webview.dart';

class CrackScreen extends StatelessWidget {
  final WifiTarget target;
  final String connectionSummary;
  final PermissionSnapshot permissions;
  final List<WiFiAccessPoint> nearbyNetworks;
  final List<WifiTarget> savedProfiles;
  final bool isScanning;
  final String? scanError;
  final VoidCallback onRequestPermissions;
  final VoidCallback onOpenSettings;
  final VoidCallback onScanNearby;
  final VoidCallback onSaveCurrent;
  final void Function(WifiTarget profile) onOpenProfile;
  final void Function(WifiTarget profile) onDeleteProfile;
  final void Function(WiFiAccessPoint ap) onSelectNetwork;

  const CrackScreen({
    super.key,
    required this.target,
    required this.connectionSummary,
    required this.permissions,
    required this.nearbyNetworks,
    required this.savedProfiles,
    required this.isScanning,
    required this.scanError,
    required this.onRequestPermissions,
    required this.onOpenSettings,
    required this.onScanNearby,
    required this.onSaveCurrent,
    required this.onOpenProfile,
    required this.onDeleteProfile,
    required this.onSelectNetwork,
  });

  IconData _signalIcon(int dBm) {
    if (dBm >= -55) return Icons.wifi;
    if (dBm >= -70) return Icons.wifi_2_bar;
    return Icons.wifi_1_bar;
  }

  @override
  Widget build(BuildContext context) {
    final candidates = PasswordCandidates.generate(target.ssid);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (!permissions.wifiReadReady)
          Card(
            color: const Color(0xFF3A1019),
            child: ListTile(
              leading: const Icon(Icons.wifi_find, color: Color(0xFFF4F4F5)),
              title: const Text('Izinkan Akses Wi-Fi'),
              subtitle: const Text(
                'Lokasi presisi + Nearby Wi-Fi wajib untuk scan Wi-Fi sekitar.',
              ),
              trailing: FilledButton(
                onPressed: permissions.anyPermanentlyDenied
                    ? onOpenSettings
                    : onRequestPermissions,
                child: Text(
                  permissions.anyPermanentlyDenied ? 'Settings' : 'Izinkan',
                ),
              ),
            ),
          ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(target.ssid, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 6),
                Text('Status Koneksi: $connectionSummary'),
                Text('BSSID: ${target.bssid}'),
                Text('Keamanan: ${target.security}'),
                Text('Gateway: ${target.routerUrl}'),
                if (target.password != null && target.password!.isNotEmpty)
                  Text('Password Tersimpan: ${target.password}'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => RouterWebView(url: target.routerUrl),
                          ),
                        );
                      },
                      icon: const Icon(Icons.router),
                      label: const Text('Buka Router'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => onOpenProfile(target),
                      icon: const Icon(Icons.qr_code_2),
                      label: const Text('Profil & QR'),
                    ),
                    OutlinedButton.icon(
                      onPressed: onSaveCurrent,
                      icon: const Icon(Icons.bookmark_add),
                      label: const Text('Simpan'),
                    ),
                    OutlinedButton.icon(
                      onPressed: isScanning ? null : onScanNearby,
                      icon: isScanning
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.radar),
                      label: Text(isScanning ? 'Memindai...' : 'Scan Sekitar'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Profil Tersimpan (${savedProfiles.length})',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (savedProfiles.isEmpty)
          const Card(
            child: ListTile(
              leading: Icon(Icons.bookmark_border),
              title: Text('Belum ada jaringan tersimpan'),
              subtitle: Text(
                'Jaringan yang terhubung atau di-scan akan tersimpan otomatis di sini.',
              ),
            ),
          )
        else
          ...savedProfiles.map(
            (profile) => Card(
              child: ListTile(
                leading: const Icon(Icons.qr_code),
                title: Text(profile.ssid),
                subtitle: Text(
                  '${profile.security} • ${profile.gatewayIp}'
                  '${(profile.password ?? '').isNotEmpty ? ' • Pass tersimpan' : ''}',
                ),
                onTap: () => onOpenProfile(profile),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => onDeleteProfile(profile),
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),
        Text(
          'Wi-Fi Sekitar (${nearbyNetworks.length})',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (scanError != null) ...[
          const SizedBox(height: 6),
          Text(scanError!, style: const TextStyle(color: Colors.amber)),
        ],
        const SizedBox(height: 8),
        if (nearbyNetworks.isEmpty)
          const Card(
            child: ListTile(
              leading: Icon(Icons.wifi_off),
              title: Text('Belum ada jaringan terdeteksi'),
              subtitle: Text('Aktifkan Wi-Fi & GPS lalu tekan Scan Sekitar.'),
            ),
          )
        else
          ...nearbyNetworks.map((ap) {
            final sec = WifiScannerService.parseSecurity(ap.capabilities);
            final displayName = ap.ssid.isEmpty ? '<Hidden SSID>' : ap.ssid;
            final isSelected = ap.bssid == target.bssid && ap.bssid.isNotEmpty;

            return Card(
              color: isSelected ? const Color(0xFF3A1019) : null,
              child: ListTile(
                leading: Icon(_signalIcon(ap.level)),
                title: Text(displayName),
                subtitle: Text('${ap.bssid} • $sec • ${ap.frequency} MHz'),
                trailing: Text('${ap.level} dBm'),
                onTap: () => onSelectNetwork(ap),
              ),
            );
          }),
        const SizedBox(height: 16),
        Text(
          'Kandidat Password (${candidates.length})',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        ...candidates.map(
          (candidate) => Card(
            child: ListTile(
              leading: const Icon(Icons.key),
              title: Text(candidate),
              trailing: IconButton(
                icon: const Icon(Icons.copy),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: candidate));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Disalin: $candidate')),
                    );
                  }
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}
