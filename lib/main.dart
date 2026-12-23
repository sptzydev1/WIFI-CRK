import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wifi_crk/screens/about_screen.dart';
import 'package:wifi_crk/screens/qr_scan_screen.dart';
import 'package:wifi_crk/screens/router_screen.dart';
import 'package:wifi_crk/screens/splash_screen.dart';
import 'package:wifi_crk/services/ios_wifi_scanner_service.dart';

enum AppThemeVariant { darkWhite, darkRed }

void main() {
  runApp(const WifiCrkApp(showSplash: true));
}

class WifiCrkApp extends StatefulWidget {
  final bool showSplash;
  final IosWifiScannerService? scannerService;

  const WifiCrkApp({
    super.key,
    this.showSplash = false,
    this.scannerService,
  });

  @override
  State<WifiCrkApp> createState() => _WifiCrkAppState();
}

class _WifiCrkAppState extends State<WifiCrkApp> {
  AppThemeVariant _themeVariant = AppThemeVariant.darkWhite;

  ThemeData _buildTheme(AppThemeVariant variant) {
    final isRed = variant == AppThemeVariant.darkRed;
    final accent = isRed ? const Color(0xFFEF4444) : const Color(0xFFF8FAFC);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.dark(
        primary: accent,
        secondary: isRed ? const Color(0xFFFCA5A5) : const Color(0xFFCBD5E1),
        surface: isRed ? const Color(0xFF1A0E10) : const Color(0xFF14171C),
      ),
      scaffoldBackgroundColor:
          isRed ? const Color(0xFF0D0708) : const Color(0xFF0B0D10),
    );
  }

  void _toggleTheme() {
    setState(() {
      _themeVariant = _themeVariant == AppThemeVariant.darkWhite
          ? AppThemeVariant.darkRed
          : AppThemeVariant.darkWhite;
    });
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.scannerService ?? IosWifiScannerService();
    final home = WifiHomeShell(
      scannerService: service,
      themeVariant: _themeVariant,
      onToggleTheme: _toggleTheme,
    );

    return MaterialApp(
      title: 'WIFI CRK',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(_themeVariant),
      home: widget.showSplash ? SplashScreen(next: home) : home,
    );
  }
}

class WifiHomeShell extends StatefulWidget {
  final IosWifiScannerService scannerService;
  final AppThemeVariant themeVariant;
  final VoidCallback onToggleTheme;

  const WifiHomeShell({
    super.key,
    required this.scannerService,
    required this.themeVariant,
    required this.onToggleTheme,
  });

  @override
  State<WifiHomeShell> createState() => _WifiHomeShellState();
}

class _WifiHomeShellState extends State<WifiHomeShell> {
  int _tabIndex = 0;
  String? _connectedSsid;
  bool _locationAllowed = false;
  bool _wifiAllowed = false;
  bool _internetAllowed = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_requestPermissions());
  }

  Future<void> _showNativeAlert(String title, String message) async {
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

  Future<void> _requestPermissions() async {
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;

    bool allowLocation = true;
    bool allowWifi = true;
    bool allowInternet = true;

    final accepted = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => StatefulBuilder(
            builder: (ctx, setDialogState) => AlertDialog(
              title: const Text('Izin Aplikasi WIFI CRK'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Lokasi (SSID Aktif)'),
                    value: allowLocation,
                    onChanged: (v) => setDialogState(() => allowLocation = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Wi-Fi (Hotspot / Interface)'),
                    value: allowWifi,
                    onChanged: (v) => setDialogState(() => allowWifi = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Internet (Uji Jaringan)'),
                    value: allowInternet,
                    onChanged: (v) => setDialogState(() => allowInternet = v),
                  ),
                ],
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
          ),
        ) ??
        false;

    if (!mounted) return;
    final locGranted = (accepted && allowLocation)
        ? await widget.scannerService.requestLocationPermission()
        : false;
    final net = await widget.scannerService.checkNetworkStatus(
      locationGranted: locGranted,
    );
    final ssid = locGranted ? await widget.scannerService.getCurrentSsid() : null;

    if (!mounted) return;
    setState(() {
      _locationAllowed = locGranted;
      _wifiAllowed = accepted && allowWifi && net.wifiInterfaceActive;
      _internetAllowed = accepted && allowInternet && net.internetReachable;
      _connectedSsid = ssid;
    });
  }

  Future<void> _runNetworkCheck() async {
    setState(() => _busy = true);
    final ssid = await widget.scannerService.getCurrentSsid() ?? _connectedSsid;
    final report = await widget.scannerService.probeWifiAddress(
      host: '192.168.1.1',
      port: 80,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _connectedSsid = ssid;
    });

    await _showNativeAlert(
      'Status Jaringan Aktif',
      'SSID: ${ssid ?? "Tidak terdeteksi"}\n'
          'Gateway TCP: ${report.detail}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isRed = widget.themeVariant == AppThemeVariant.darkRed;
    final pages = [
      ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('SSID Wi-Fi Tersambung', style: TextStyle(fontSize: 12)),
                  const SizedBox(height: 4),
                  Text(
                    _connectedSsid ?? 'Tidak terdeteksi',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      Chip(label: Text('Lokasi: ${_locationAllowed ? "OK" : "Off"}')),
                      Chip(label: Text('Wi-Fi: ${_wifiAllowed ? "OK" : "Off"}')),
                      Chip(label: Text('Internet: ${_internetAllowed ? "OK" : "Off"}')),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _busy ? null : _runNetworkCheck,
                    icon: const Icon(Icons.wifi_find),
                    label: const Text('Cek Jaringan Aktif'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _requestPermissions,
                    icon: const Icon(Icons.verified_user_outlined),
                    label: const Text('Atur Ulang Izin Aplikasi'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      QrScanScreen(scannerService: widget.scannerService),
      RouterScreen(scannerService: widget.scannerService),
      const AboutScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('WIFI CRK'),
        actions: [
          IconButton(
            tooltip: isRed ? 'Tema Dark White' : 'Tema Dark Red',
            onPressed: widget.onToggleTheme,
            icon: Icon(isRed ? Icons.contrast : Icons.palette_outlined),
          ),
        ],
      ),
      body: pages[_tabIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.hub), label: 'crack'),
          NavigationDestination(icon: Icon(Icons.qr_code_scanner), label: 'scan'),
          NavigationDestination(icon: Icon(Icons.router), label: 'router'),
          NavigationDestination(icon: Icon(Icons.info_outline), label: 'about'),
        ],
      ),
    );
  }
}
