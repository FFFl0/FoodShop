String rub(num v, {bool kopecks = false}) {
  final s = kopecks ? v.toStringAsFixed(2).replaceAll('.', ',') : v.round().toString();
  final parts = s.split(',');
  final digits = parts[0];
  final b = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0 && digits[i - 1] != '-') b.write(' ');
    b.write(digits[i]);
  }
  if (parts.length > 1) b.write(',${parts[1]}');
  return '$b ₽';
}

String grams(num g) {
  if (g >= 1000) {
    final kg = g / 1000;
    return '${kg.toStringAsFixed(kg >= 10 ? 0 : 1).replaceAll('.', ',')} кг';
  }
  return '${g.round()} г';
}

String dateShort(DateTime? d) {
  if (d == null) return 'никогда';
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(d.day)}.${two(d.month)}.${d.year} ${two(d.hour)}:${two(d.minute)}';
}

String plural(int n, String one, String few, String many) {
  final m10 = n % 10, m100 = n % 100;
  if (m10 == 1 && m100 != 11) return one;
  if (m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14)) return few;
  return many;
}
