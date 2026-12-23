import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wifi_crk/models/wifi_models.dart';
import 'package:wifi_crk/screens/wifi_detail_screen.dart';
import 'package:wifi_crk/services/ios_wifi_scanner_service.dart';

class WifiCrackScreen extends StatefulWidget {
  final WifiNetwork network;
  final IosWifiScannerService scannerService;

  const WifiCrackScreen({
    super.key,
    required this.network,
    required this.scannerService,
  });

  @override
  State<WifiCrackScreen> createState() => _WifiCrackScreenState();
}

class _WifiCrackScreenState extends State<WifiCrackScreen> {
  static const List<String> _defaultSuffixes = ['01', '02', '03', '123'];

  bool _isRunning = false;
  bool _stopRequested = false;
  String _currentCandidate = '-';
  String _statusText = 'Siap mencoba pola acak';
  final List<String> _tried = [];

  List<String> _buildCandidates() {
    final base = widget.network.normalizedBase;
    return [for (final suffix in _defaultSuffixes) '$base$suffix'];
  }

  Future<void> _startAttempt() async {
    if (_isRunning) return;
    final candidates = _buildCandidates();

    setState(() {
      _isRunning = true;
      _stopRequested = false;
      _tried.clear();
      _statusText = 'Memulai percobaan satu per satu...';
    });

    for (final candidate in candidates) {
      if (_stopRequested || !mounted) break;
      setState(() {
        _currentCandidate = candidate;
        _statusText = 'Mencoba $candidate';
      });

      await Future<void>.delayed(const Duration(milliseconds: 550));
      if (_stopRequested || !mounted) break;

      final matched = await widget.scannerService
          .testCandidatePassword(widget.network, candidate);
      if (!mounted) return;

      setState(() => _tried.add(candidate));

      if (matched) {
        setState(() {
          _isRunning = false;
          _statusText = 'Berhasil terhubung';
        });
        await Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => WifiDetailScreen(
              result: WifiConnectionResult(
                network: widget.network,
                status: 'Terhubung',
                password: candidate,
              ),
            ),
          ),
        );
        return;
      }
    }

    if (!mounted) return;
    setState(() {
      _isRunning = false;
      _statusText = _stopRequested
          ? 'Proses dihentikan pengguna'
          : 'Tidak ada kandidat yang cocok';
    });
  }

  void _stopAttempt() {
    if (!_isRunning) return;
    setState(() {
      _stopRequested = true;
      _statusText = 'Menghentikan...';
    });
  }

  @override
  void initState() {
    super.initState();
    unawaited(_startAttempt());
  }

  @override
  void dispose() {
    _stopRequested = true;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final candidates = _buildCandidates();

    return Scaffold(
      backgroundColor: const Color(0xFF0D0F12),
      appBar: AppBar(
        backgroundColor: const Color(0xFF14181F),
        foregroundColor: const Color(0xFFF8FAFC),
        title: Text('Crack ${widget.network.ssid}'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF161B22),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF2A323D)),
              ),
              child: Column(
                children: [
                  if (_isRunning)
                    const CircularProgressIndicator(color: Color(0xFF38BDF8))
                  else
                    const Icon(Icons.wifi_lock, size: 42, color: Color(0xFF38BDF8)),
                  const SizedBox(height: 12),
                  Text(
                    _statusText,
                    style: const TextStyle(
                      color: Color(0xFFF8FAFC),
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Kandidat aktif: $_currentCandidate',
                    style: const TextStyle(color: Color(0xFF94A3B8)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Pola default: ${candidates.join(", ")}',
              style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 13),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _isRunning ? null : _startAttempt,
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Mulai Ulang'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isRunning ? _stopAttempt : null,
                    icon: const Icon(Icons.stop),
                    label: const Text('Berhenti'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Riwayat Percobaan',
              style: TextStyle(color: Color(0xFFF8FAFC), fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                itemCount: _tried.length,
                itemBuilder: (context, index) => ListTile(
                  dense: true,
                  leading: const Icon(Icons.key, color: Color(0xFF94A3B8)),
                  title: Text(
                    _tried[index],
                    style: const TextStyle(color: Color(0xFFF8FAFC)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
