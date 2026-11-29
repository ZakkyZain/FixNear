String rupiah(int amount) {
  final neg = amount < 0;
  final digits = amount.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write('.');
    buf.write(digits[i]);
  }
  return '${neg ? '-' : ''}Rp ${buf.toString()}';
}

String rupiahShort(int amount) {
  if (amount >= 1000000) {
    final m = (amount / 1000000).toStringAsFixed(1).replaceAll('.', ',');
    return 'Rp ${m}jt';
  }
  if (amount >= 1000) {
    return 'Rp ${(amount / 1000).round()}rb';
  }
  return rupiah(amount);
}

String dayLabel(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(d.year, d.month, d.day);
  final diff = today.difference(target).inDays;
  if (diff == 0) return 'Hari ini';
  if (diff == 1) return 'Kemarin';
  return '${d.day}/${d.month}/${d.year}';
}

String listTime(DateTime t) => clock(t);

String clock(DateTime t) {
  final hh = t.hour.toString().padLeft(2, '0');
  final mm = t.minute.toString().padLeft(2, '0');
  return '$hh.$mm';
}
