import 'package:flutter/material.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0F12),
      appBar: AppBar(
        backgroundColor: const Color(0xFF14181F),
        foregroundColor: const Color(0xFFF8FAFC),
        title: const Text('Tentang Aplikasi'),
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.wifi_find, size: 72, color: Color(0xFF38BDF8)),
              SizedBox(height: 16),
              Text(
                'WIFI CRK',
                style: TextStyle(
                  color: Color(0xFFF8FAFC),
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Khusus iOS • Uji pola passphrase lokal & QR sharing.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFCBD5E1)),
              ),
              SizedBox(height: 20),
              Text(
                'copyright by ikyy',
                style: TextStyle(
                  color: Color(0xFF94A3B8),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
