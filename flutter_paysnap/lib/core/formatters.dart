/// Formatting helpers for Malaysian Ringgit (RM) and percentages.
String formatRm(double amount, {int decimals = 2}) {
  final safe = amount.isFinite ? amount : 0.0;
  final isNegative = safe < 0;
  final fixed = safe.abs().toStringAsFixed(decimals);
  final parts = fixed.split('.');
  final wholeWithCommas = parts[0].replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]},',
  );
  final sign = isNegative ? '-' : '';
  if (decimals <= 0 || parts.length < 2) {
    return '${sign}RM $wholeWithCommas';
  }
  return '${sign}RM $wholeWithCommas.${parts[1]}';
}

String formatRmCompact(double amount) {
  final safe = amount.isFinite ? amount : 0.0;
  final isNegative = safe < 0;
  final abs = safe.abs();
  final sign = isNegative ? '-' : '';
  if (abs >= 1000000) {
    return '${sign}RM ${(abs / 1000000).toStringAsFixed(2)}M';
  }
  if (abs >= 1000) {
    final k = abs / 1000;
    return '${sign}RM ${k == k.roundToDouble() ? k.toStringAsFixed(0) : k.toStringAsFixed(1)}k';
  }
  return formatRm(safe, decimals: 0);
}

String formatPercent(double value, {int decimals = 1}) {
  final safe = value.isFinite ? value : 0.0;
  return '${safe.toStringAsFixed(decimals)}%';
}

/// Formats rate percentages cleanly: 11.0 -> "11", 5.5 -> "5.5".
String formatRatePct(double value) {
  final safe = value.isFinite ? value : 0.0;
  final rounded1 = (safe * 10.0).roundToDouble() / 10.0;
  return rounded1 == rounded1.roundToDouble()
      ? rounded1.toStringAsFixed(0)
      : rounded1.toStringAsFixed(1);
}
