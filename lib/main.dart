import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:wifi_scan/wifi_scan.dart';
import 'models/wifi_target.dart';
import 'screens/about_screen.dart';
import 'screens/crack_screen.dart';
import 'screens/scan_screen.dart';
import 'services/notification_service.dart';
import 'services/permission_service.dart';
import 'services/saved_wifi_service.dart';
import 'services/wifi_scanner_service.dart';
import 'widgets/wifi_profile_sheet.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.init();
  runApp(const WifiCrkApp());
}

class WifiCrkApp extends StatelessWidget {
  const WifiCrkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WIFI CRK',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF120B0D),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFE11D48),
          secondary: Color(0xFFF4F4F5),
          surface: Color(0xFF1D1216),
        ),
      ),
      home: const WifiCrkHome(),
    );
  }
}

class WifiCrkHome extends StatefulWidget {
  const WifiCrkHome({super.key});

  @override
  State<WifiCrkHome> createState() => _WifiCrkHomeState();
}

class _WifiCrkHomeState extends State<WifiCrkHome> {
  int _tabIndex = 0;
  StreamSubscription<List<ConnectivityResult>>? _connSub;
  StreamSubscription<List<WiFiAccessPoint>>? _scanSub;
  String _connectionSummary = 'Memeriksa...';
  List<WiFiAccessPoint> _nearbyNetworks = const [];
  List<WifiTarget> _savedProfiles = const [];
  bool _isScanning = false;
  String? _scanError;

  PermissionSnapshot _permissions = const PermissionSnapshot(
    location: false,
    nearbyWifi: false,
    camera: false,
    notifications: false,
    anyPermanentlyDenied: false,
  );

  WifiTarget _target = const WifiTarget(
    ssid: 'Belum terdeteksi',
    gatewayIp: '192.168.1.1',
  );

  @override
  void initState() {
    super.initState();
    _loadSavedProfiles();

    _scanSub = WifiScannerService.resultsStream().listen((results) {
      results.sort((a, b) => b.level.compareTo(a.level));
      if (!mounted) return;
      setState(() {
        _nearbyNetworks = results;
        _isScanning = false;
        _scanError = null;
      });
    });

    _connSub = Connectivity().onConnectivityChanged.listen((results) async {
      if (!mounted) return;
      final labels = results.map((r) => r.name).join(', ');
      setState(() {
        _connectionSummary = labels.isEmpty ? 'Offline' : labels;
      });
      await _syncNetworkDetails();
      if (results.contains(ConnectivityResult.wifi) && _isValidSsid(_target.ssid)) {
        final list = await SavedWifiService.saveProfile(
          _target.copyWith(connectedAt: DateTime.now()),
        );
        if (mounted) setState(() => _savedProfiles = list);
      }
    });

    _refreshAll(request: false);
  }

  @override
  void dispose() {
    _connSub?.cancel();
    _scanSub?.cancel();
    super.dispose();
  }

  bool _isValidSsid(String ssid) =>
      ssid.isNotEmpty &&
      ssid != 'Belum terdeteksi' &&
      ssid != 'Tidak terhubung Wi-Fi';

  Future<void> _loadSavedProfiles() async {
    final list = await SavedWifiService.loadProfiles();
    if (!mounted) return;
    setState(() => _savedProfiles = list);
  }

  Future<void> _syncNetworkDetails() async {
    final info = NetworkInfo();
    final rawSsid = await info.getWifiName();
    final bssid = await info.getWifiBSSID();
    final gateway = await info.getWifiGatewayIP();

    final cleanSsid = (rawSsid ?? '').replaceAll('"', '').trim();
    if (!mounted) return;
    setState(() {
      _target = _target.copyWith(
        ssid: cleanSsid.isEmpty ? _target.ssid : cleanSsid,
        bssid: (bssid == null || bssid.isEmpty) ? _target.bssid : bssid,
        gatewayIp: (gateway == null || gateway.isEmpty) ? '192.168.1.1' : gateway,
      );
    });
  }

  Future<void> _scanNearbyWifi() async {
    setState(() {
      _isScanning = true;
      _scanError = null;
    });

    final err = await WifiScannerService.checkCanScan();
    if (err != null) {
      if (!mounted) return;
      setState(() {
        _isScanning = false;
        _scanError = err;
      });
      return;
    }

    final started = await WifiScannerService.triggerScan();
    final cached = await WifiScannerService.getLatestResults();
    if (!mounted) return;
    setState(() {
      if (cached.isNotEmpty) _nearbyNetworks = cached;
      if (!started) {
        _isScanning = false;
        _scanError = 'Scan dibatasi throttle Android, menampilkan hasil terbaru.';
      }
    });
  }

  Future<void> _refreshAll({required bool request}) async {
    final snap = request
        ? await PermissionService.requestAll()
        : await PermissionService.checkAll();
    if (!mounted) return;
    setState(() => _permissions = snap);
    await _syncNetworkDetails();
    if (snap.wifiReadReady) {
      await _scanNearbyWifi();
    }
  }

  Future<void> _requestCameraOnly() async {
    final granted = await PermissionService.requestCamera();
    final snap = await PermissionService.checkAll();
    if (!mounted) return;
    setState(() => _permissions = snap);
    if (!granted && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Izin kamera ditolak.')),
      );
    }
  }

  Future<void> _saveProfile(WifiTarget profile) async {
    final list = await SavedWifiService.saveProfile(
      profile.copyWith(connectedAt: profile.connectedAt ?? DateTime.now()),
    );
    if (!mounted) return;
    setState(() {
      _savedProfiles = list;
      if (profile.ssid == _target.ssid) _target = profile;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Profil ${profile.ssid} tersimpan')),
    );
  }

  Future<void> _deleteProfile(WifiTarget profile) async {
    final list = await SavedWifiService.removeProfile(profile);
    if (!mounted) return;
    setState(() => _savedProfiles = list);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Profil ${profile.ssid} dihapus')),
    );
  }

  void _openProfileSheet(WifiTarget profile) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1D1216),
      builder: (_) => WifiProfileSheet(
        target: profile,
        onSave: _saveProfile,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      CrackScreen(
        target: _target,
        connectionSummary: _connectionSummary,
        permissions: _permissions,
        nearbyNetworks: _nearbyNetworks,
        savedProfiles: _savedProfiles,
        isScanning: _isScanning,
        scanError: _scanError,
        onRequestPermissions: () => _refreshAll(request: true),
        onOpenSettings: PermissionService.openSettings,
        onScanNearby: _scanNearbyWifi,
        onSaveCurrent: () => _saveProfile(_target),
        onOpenProfile: _openProfileSheet,
        onDeleteProfile: _deleteProfile,
        onSelectNetwork: (ap) {
          setState(() {
            _target = _target.copyWith(
              ssid: ap.ssid.isEmpty ? '<Hidden SSID>' : ap.ssid,
              bssid: ap.bssid,
              security: WifiScannerService.parseSecurity(ap.capabilities),
              isHidden: ap.ssid.isEmpty,
            );
          });
        },
      ),
      ScanScreen(
        cameraGranted: _permissions.camera,
        onRequestCamera: _requestCameraOnly,
        onOpenSettings: PermissionService.openSettings,
        onParsed: (parsed) async {
          final merged = parsed.copyWith(gatewayIp: _target.gatewayIp);
          final list = await SavedWifiService.saveProfile(merged);
          if (!mounted) return;
          setState(() {
            _target = merged;
            _savedProfiles = list;
            _tabIndex = 0;
          });
          await NotificationService.show(
            id: 101,
            title: 'QR Wi-Fi Tersimpan',
            body: 'SSID: ${merged.ssid} (${merged.security})',
          );
          _openProfileSheet(merged);
        },
      ),
      AboutScreen(
        permissions: _permissions,
        onRequestAll: () => _refreshAll(request: true),
        onOpenSettings: PermissionService.openSettings,
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('WIFI CRK')),
      body: pages[_tabIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.wifi_lock), label: 'Crack'),
          NavigationDestination(icon: Icon(Icons.qr_code_scanner), label: 'Scan'),
          NavigationDestination(icon: Icon(Icons.info_outline), label: 'About'),
        ],
      ),
    );
  }
}
