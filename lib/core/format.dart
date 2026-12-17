import 'package:intl/intl.dart';

/// Set from the server settings (`currency_symbol`).
String currencySymbol = '₦';

/// Like the website: no trailing .00 on whole amounts.
String money(num n) {
  final whole = n == n.roundToDouble();
  return '$currencySymbol${NumberFormat(whole ? '#,##0' : '#,##0.00').format(n)}';
}

String qtyText(num n) {
  var s = n.toStringAsFixed(2);
  s = s.replaceFirst(RegExp(r'0+$'), '');
  s = s.replaceFirst(RegExp(r'\.$'), '');
  return s;
}

String niceDate(String raw) {
  final d = DateTime.tryParse(raw.replaceFirst(' ', 'T'));
  return d == null ? raw : DateFormat('d MMM yyyy').format(d);
}
