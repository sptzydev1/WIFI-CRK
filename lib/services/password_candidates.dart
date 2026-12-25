class PasswordCandidates {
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

  static List<String> generate(String ssid) {
    final normalized = ssid.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '');
    final set = <String>{
      '12345678',
      ..._suffixes,
      if (normalized.isNotEmpty) ...[
        for (final suffix in _suffixes) '$normalized$suffix',
        '${normalized}12345678',
      ],
    };
    return set.toList();
  }
}
