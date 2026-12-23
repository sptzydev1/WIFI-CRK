import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wifi_crk/models/wifi_models.dart';
import 'package:wifi_crk/screens/about_screen.dart';
import 'package:wifi_crk/screens/splash_screen.dart';
import 'package:wifi_crk/screens/wifi_detail_screen.dart';
import 'package:wifi_crk/services/ios_wifi_scanner_service.dart';
import 'package:wifi_crk/services/wifi_password_generator.dart';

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
  final TextEditingController _ssidController = TextEditingController();
  final TextEditingController _addressController =
      TextEditingController(text: '192.168.1.1');
  final TextEditingController _passwordController = TextEditingController();

  String? _connectedSsid;
  bool _locationAllowed = false;
  bool _wifiAllowed = false;
  bool _internetAllowed = false;
  bool _checking = false;
  String _probeStatus = 'Belum diproses';

  @override
  void initState() {
    super.initState();
    unawaited(_showAccessPermissionPopup());
  }

  @override
  void dispose() {
    _ssidController.dispose();
    _addressController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _showAccessPermissionPopup() async {
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;

    bool allowLocation = true;
    bool allowWifi = true;
    bool allowInternet = true;

    final confirmed = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => StatefulBuilder(
            builder: (ctx, setDialogState) => AlertDialog(
              title: const Text('Izinkan Akses Aplikasi'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Izinkan WIFI CRK menggunakan Lokasi, Wi-Fi, dan Internet untuk membaca SSID aktif serta menguji alamat jaringan.',
                  ),
                  const SizedBox(height: 12),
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
                    title: const Text('Internet (Uji Koneksi)'),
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

    final locGranted = (confirmed && allowLocation)
        ? await widget.scannerService.requestLocationPermission()
        : false;
    final net = await widget.scannerService.checkNetworkStatus(
      locationGranted: locGranted,
    );
    final ssid = locGranted ? await widget.scannerService.getCurrentSsid() : null;

    if (!mounted) return;
    setState(() {
      _locationAllowed = locGranted;
      _wifiAllowed = confirmed && allowWifi && net.wifiInterfaceActive;
      _internetAllowed = confirmed && allowInternet && net.internetReachable;
      _connectedSsid = ssid;
      if (ssid != null && _ssidController.text.trim().isEmpty) {
        _ssidController.text = ssid;
      }
    });
  }

  Future<void> _refreshConnectedSsid() async {
    final ssid = await widget.scannerService.getCurrentSsid();
    if (!mounted) return;
    setState(() {
      _connectedSsid = ssid;
      if (ssid != null) {
        _ssidController.text = ssid;
      }
    });
  }

  Future<void> _runAddressCheck() async {
    if (!_internetAllowed && !_wifiAllowed) {
      await _showAccessPermissionPopup();
      if (!_internetAllowed && !_wifiAllowed) return;
    }

    final ssid = _ssidController.text.trim().isEmpty
        ? (_connectedSsid ?? 'Unknown-SSID')
        : _ssidController.text.trim();
    final address = _addressController.text.trim();
    final candidates = WifiPasswordGenerator.generateCandidates(ssid);

    setState(() {
      _checking = true;
      _probeStatus = 'Menguji $address ...';
    });

    final report =
        await widget.scannerService.probeWifiAddress(rawAddress: address);
    if (!mounted) return;

    setState(() {
      _checking = false;
      _probeStatus = report.reachable
          ? 'Terjangkau: ${report.detail}'
          : 'Gagal/Timeout: ${report.detail}';
    });

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WifiDetailScreen(
          result: WifiConnectionResult(
            network: WifiNetwork(
              ssid: ssid,
              signalDbm: report.reachable ? -48 : -88,
              security: _passwordController.text.isEmpty ? 'Open' : 'WPA2-PSK',
              isSecured: _passwordController.text.isNotEmpty,
            ),
            status: report.reachable ? 'Alamat Aktif' : 'Tidak Terjangkau',
            password: _passwordController.text,
            probeDetail: report.detail,
            candidatePasswords: candidates,
          ),
        ),
      ),
    );
  }

  Future<void> _connectToWifi() async {
    final ssid = _ssidController.text.trim();
    final password = _passwordController.text;

    if (ssid.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan nama SSID terlebih dahulu.')),
      );
      return;
    }

    setState(() {
      _checking = true;
      _probeStatus = 'Meminta iOS menyambung ke $ssid...';
    });

    final ok = await widget.scannerService.connectToWifi(
      ssid: ssid,
      password: password,
    );
    if (!mounted) return;

    setState(() {
      _checking = false;
      _probeStatus = ok
          ? 'Berhasil meminta sambung ke $ssid'
          : 'Gagal menyambung. Cek password atau entitlement Hotspot.';
    });

    if (ok) {
      unawaited(_refreshConnectedSsid());
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Permintaan koneksi ke "$ssid" diproses iOS.'
              : 'Gagal menyambung ke "$ssid". Cek entitlement Hotspot.',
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
            tooltip: 'Izin Akses',
            onPressed: _showAccessPermissionPopup,
            icon: const Icon(Icons.verified_user_outlined),
          ),
          IconButton(
            tooltip: 'About',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
            ),
            icon: const Icon(Icons.info_outline),
          ),
        ],
      ),
      body: ListView(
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
                    'SSID Wi-Fi Terhubung',
                    style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _connectedSsid ?? 'Tidak terdeteksi / Manual',
                        style: const TextStyle(
                          color: Color(0xFFF8FAFC),
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _refreshConnectedSsid,
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text('Cek'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      Chip(label: Text('Lokasi: ${_locationAllowed ? "OK" : "Off"}')),
                      Chip(label: Text('Wi-Fi: ${_wifiAllowed ? "OK" : "Off"}')),
                      Chip(label: Text('Internet: ${_internetAllowed ? "OK" : "Off"}')),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _ssidController,
                    decoration: const InputDecoration(
                      labelText: 'Input SSID Wi-Fi',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _addressController,
                    decoration: const InputDecoration(
                      labelText: 'Input Alamat Wi-Fi (IP / Host:Port)',
                      hintText: '192.168.1.1 atau 192.168.1.1:80',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Password Wi-Fi (untuk QR / Hotspot)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _checking ? null : _runAddressCheck,
                    icon: _checking
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.lan),
                    label: const Text('Proses Uji Alamat Wi-Fi'),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.tonalIcon(
                    onPressed: _checking ? null : _connectToWifi,
                    icon: const Icon(Icons.wifi),
                    label: const Text('Hubungkan ke Wi-Fi (iOS)'),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Status: $_probeStatus',
                    style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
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
