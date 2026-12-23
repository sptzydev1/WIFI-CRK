import 'package:flutter/material.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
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
                  'Utilitas iOS untuk mengecek SSID aktif (bila diizinkan), uji TCP gateway, scan QR Wi-Fi untuk koneksi terarah, dan membuka panel router di dalam aplikasi.',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
