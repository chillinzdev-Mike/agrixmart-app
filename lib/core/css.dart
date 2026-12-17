import 'package:flutter/material.dart';

/// Tiny CSS helpers so hero slides configured in the website admin
/// (hex colours, rgba(...) and linear-gradient(...)) render the same in the app.
Color? parseCssColor(String? raw) {
  if (raw == null) return null;
  final s = raw.trim().toLowerCase();
  if (s.isEmpty) return null;
  if (s.startsWith('#')) {
    var h = s.substring(1);
    if (h.length == 3) h = h.split('').map((c) => '$c$c').join();
    if (h.length == 6) h = 'ff$h';
    final v = int.tryParse(h, radix: 16);
    return (v == null || h.length != 8) ? null : Color(v);
  }
  final m = RegExp(r'rgba?\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*(?:,\s*([\d.]+))?\s*\)').firstMatch(s);
  if (m != null) {
    return Color.fromRGBO(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!), double.tryParse(m[4] ?? '1') ?? 1);
  }
  if (s == 'white') return Colors.white;
  if (s == 'black') return Colors.black;
  return null;
}

LinearGradient? parseCssGradient(String? raw) {
  if (raw == null || !raw.toLowerCase().contains('gradient')) return null;
  final colors = <Color>[];
  for (final m in RegExp(r'rgba?\([^)]*\)|#[0-9a-fA-F]{3,8}\b').allMatches(raw)) {
    final c = parseCssColor(m[0]);
    if (c != null) colors.add(c);
  }
  if (colors.length < 2) return null;
  final deg = double.tryParse(RegExp(r'(-?\d+(?:\.\d+)?)deg').firstMatch(raw)?[1] ?? '') ?? 180;
  Alignment a, b;
  if (deg == 90) {
    a = Alignment.centerLeft; b = Alignment.centerRight;
  } else if (deg == 270) {
    a = Alignment.centerRight; b = Alignment.centerLeft;
  } else if (deg == 0) {
    a = Alignment.bottomCenter; b = Alignment.topCenter;
  } else if (deg > 90 && deg < 180) {
    a = Alignment.topLeft; b = Alignment.bottomRight;
  } else if (deg > 0 && deg < 90) {
    a = Alignment.bottomLeft; b = Alignment.topRight;
  } else {
    a = Alignment.topCenter; b = Alignment.bottomCenter;
  }
  return LinearGradient(begin: a, end: b, colors: colors);
}
