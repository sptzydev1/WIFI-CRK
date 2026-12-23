import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wifi_crk/models/wifi_models.dart';
import 'package:wifi_crk/screens/about_screen.dart';
import 'package:wifi_crk/screens/splash_screen.dart';
import 'package:wifi_crk/screens/wifi_crack_screen.dart';
import 'package:wifi_crk/services/ios_wifi_scanner_service.dart';

void main() {
  runApp(const WifiCrkApp(showSplash: true));
}

class WifiCrkApp extends StatelessWidget {
  final bool showSplash;
  final IosWifiScannerService? scannerService;

  const WifiCrkApp({
    super.key,
    this.showSplash = false,
    this.scannerService,
  });

  @override
  Widget build(BuildContext context) {
    final service = scannerService ?? IosWifiScannerService();
    final home = WifiHomeScreen(scannerService: service);

    return MaterialApp(
      title: 'WIFI CRK',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF38BDF8),
          surface: Color(0xFF14181F),
        ),
        scaffoldBackgroundColor: const Color(0xFF0D0F12),
      ),
      home: showSplash ? SplashScreen(next: home) : home,
    );
  }
}

class WifiHomeScreen extends StatefulWidget {
  final IosWifiScannerService scannerService;

  const WifiHomeScreen({super.key, required this.scannerService});

  @override
  State<WifiHomeScreen> createState() => _WifiHomeScreenState();
}

class _WifiHomeScreenState extends State<WifiHomeScreen> {
  final TextEditingController _manualSsidController = TextEditingController();
  bool _permissionGranted = false;

  @override
  void initState() {
    super.initState();
    unawaited(_initPermissionFlow());
  }

  @override
  void dispose() {
    _manualSsidController.dispose();
    super.dispose();
  }

  Future<void> _initPermissionFlow() async {
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;

    final allow = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: const Text('Izinkan Akses Wi-Fi'),
            content: const Text(
              'WIFI CRK berjalan khusus iOS. Karena iOS membatasi scan SSID sekitar, masukkan nama SSID manual atau buka Pengaturan Wi-Fi.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Tolak'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Izinkan'),
              ),
            ],
          ),
        ) ??
        false;

    if (!mounted) return;
    if (!allow) {
      setState(() => _permissionGranted = false);
      return;
    }

    final granted = await widget.scannerService.requestWifiPermission();
    if (!mounted) return;
    setState(() => _permissionGranted = granted);
  }

  void _openManualCrack() {
    final ssid = _manualSsidController.text.trim();
    if (ssid.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WifiCrackScreen(
          network: WifiNetwork(ssid: ssid, signalDbm: -50, security: 'WPA2-PSK'),
          scannerService: widget.scannerService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('WIFI CRK'),
        actions: [
          IconButton(
            tooltip: 'About',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
            ),
            icon: const Icon(Icons.info_outline),
          ),
        ],
      ),
      body: !_permissionGranted
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.wifi_off, size: 48, color: Color(0xFF94A3B8)),
                    const SizedBox(height: 12),
                    const Text(
                      'Akses Wi-Fi belum diizinkan.',
                      style: TextStyle(color: Color(0xFFF8FAFC)),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _initPermissionFlow,
                      child: const Text('Izinkan Akses Wi-Fi'),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Card(
                  color: const Color(0xFF161B22),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Mode Khusus iOS',
                          style: TextStyle(
                            color: Color(0xFFF8FAFC),
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Masukkan nama Wi-Fi secara manual untuk menguji pola passphrase (contoh: yantowifi) atau buka Pengaturan Wi-Fi iOS.',
                          style: TextStyle(color: Color(0xFFCBD5E1)),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _manualSsidController,
                          decoration: const InputDecoration(
                            labelText: 'Nama SSID Manual (contoh: yantowifi)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: _openManualCrack,
                          icon: const Icon(Icons.wifi_find),
                          label: const Text('Lanjut Uji Pola'),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: widget.scannerService.openWifiSettings,
                          icon: const Icon(Icons.settings),
                          label: const Text('Buka Pengaturan Wi-Fi'),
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
