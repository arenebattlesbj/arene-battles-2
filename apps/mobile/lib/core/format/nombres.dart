String formatCompact(int value) {
  final absolute = value.abs();
  if (absolute < 1000) return '$value';
  final suffix = absolute >= 999950 ? 'M' : 'k';
  final divisor = suffix == 'M' ? 1000000 : 1000;
  final compact = (value / divisor)
      .toStringAsFixed(1)
      .replaceFirst(RegExp(r'\.0$'), '');
  return '${compact.replaceAll('.', ',')} $suffix';
}

String formatNumber(int value) {
  final digits = value.abs().toString();
  final groups = <String>[];
  for (var end = digits.length; end > 0; end -= 3) {
    final start = (end - 3).clamp(0, digits.length);
    groups.insert(0, digits.substring(start, end));
  }
  return '${value < 0 ? '-' : ''}${groups.join(' ')}';
}
