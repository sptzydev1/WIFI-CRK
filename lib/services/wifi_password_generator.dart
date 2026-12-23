class WifiPasswordGenerator {
  static const List<String> _suffixes = [
    '123',
    '1234',
    '123456',
    '01',
    '02',
    '03',
    '04',
    '05',
    '99',
    '25',
  ];

  static List<String> generateCandidates(String ssid) {
    final cleaned = ssid.trim().toLowerCase();
    if (cleaned.isEmpty) {
      return const ['12345678'];
    }

    final parts = cleaned
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    final out = <String>{};

    if (parts.length >= 2) {
      final first = parts.first.replaceAll(RegExp(r'[^a-z0-9]'), '');
      final last = parts.last.replaceAll(RegExp(r'[^a-z0-9]'), '');
      for (final s in _suffixes) {
        if (first.isNotEmpty) out.add('$first$s');
        if (last.isNotEmpty) out.add('$last$s');
      }
    } else {
      final compact = cleaned.replaceAll(RegExp(r'[^a-z0-9]'), '');
      for (final s in _suffixes) {
        if (compact.isNotEmpty) out.add('$compact$s');
      }
    }

    out.add('12345678');
    return out.toList();
  }

  static String formatEntry(String ssid, String password) =>
      'SSID : $ssid\nPASSWD : $password';
}
