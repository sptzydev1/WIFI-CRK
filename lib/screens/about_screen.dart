import 'package:flutter/material.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: const [
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'WIFI CRK',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  SizedBox(height: 8),
                  Text('copyright by ikyy'),
                  SizedBox(height: 12),
                  Text(
                    'Utilitas iOS untuk membaca SSID aktif (jika diizinkan), menguji konektivitas alamat IP/host via TCP, membuat payload QR Wi-Fi, menyusun daftar kandidat pola lokal, dan meminta koneksi via NEHotspotConfigurationManager.',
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
