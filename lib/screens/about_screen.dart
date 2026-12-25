import 'package:flutter/material.dart';
import '../services/permission_service.dart';

class AboutScreen extends StatelessWidget {
  final PermissionSnapshot permissions;
  final VoidCallback onRequestAll;
  final VoidCallback onOpenSettings;

  const AboutScreen({
    super.key,
    required this.permissions,
    required this.onRequestAll,
    required this.onOpenSettings,
  });

  Widget _permRow(String label, bool granted) {
    return ListTile(
      dense: true,
      leading: Icon(
        granted ? Icons.check_circle : Icons.error_outline,
        color: granted ? Colors.greenAccent : Colors.amber,
      ),
      title: Text(label),
      trailing: Text(granted ? 'Granted' : 'Denied'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Card(
          child: ListTile(
            leading: Icon(Icons.android),
            title: Text('WIFI CRK • com.ikyyproject.wifi_crk'),
            subtitle: Text('Real-time AP scanner, saved QR profiles, & router viewer'),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              _permRow('Location (SSID/Gateway)', permissions.location),
              _permRow('Nearby Wi-Fi Devices (Android 13+)', permissions.nearbyWifi),
              _permRow('Camera (QR Scanner)', permissions.camera),
              _permRow('Notifications (Alerts)', permissions.notifications),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton(
              onPressed: onRequestAll,
              child: const Text('Minta Semua Izin'),
            ),
            OutlinedButton(
              onPressed: onOpenSettings,
              child: const Text('Buka App Settings'),
            ),
          ],
        ),
      ],
    );
  }
}
