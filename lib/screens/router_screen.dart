import 'dart:async';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:wifi_crk/services/ios_wifi_scanner_service.dart';

class RouterScreen extends StatefulWidget {
  final IosWifiScannerService scannerService;

  const RouterScreen({super.key, required this.scannerService});

  @override
  State<RouterScreen> createState() => _RouterScreenState();
}

class _RouterScreenState extends State<RouterScreen> {
  static const List<String> _autoHosts = [
    '192.168.1.1',
    '192.168.0.1',
    '192.168.100.1',
  ];

  late final WebViewController _controller;
  bool _detecting = true;
  int _progress = 0;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) => setState(() => _progress = p),
          onWebResourceError: (err) async {
            if (!mounted) return;
            await showDialog<void>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Halaman Router Gagal Dimuat'),
                content: Text(err.description),
                actions: [
                  FilledButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('OK'),
                  ),
                ],
              ),
            );
          },
        ),
      );
    unawaited(_resolveAndLoadRouter());
  }

  Future<void> _resolveAndLoadRouter() async {
    setState(() {
      _detecting = true;
      _progress = 0;
    });

    String targetHost = _autoHosts.first;
    for (final host in _autoHosts) {
      final report = await widget.scannerService.probeWifiAddress(
        host: host,
        port: 80,
      );
      if (report.reachable) {
        targetHost = host;
        break;
      }
    }

    if (!mounted) return;
    setState(() => _detecting = false);
    await _controller.loadRequest(Uri.parse('http://$targetHost'));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (_detecting || (_progress > 0 && _progress < 100))
          LinearProgressIndicator(
            value: _detecting ? null : _progress / 100,
          ),
        Expanded(child: WebViewWidget(controller: _controller)),
      ],
    );
  }
}
