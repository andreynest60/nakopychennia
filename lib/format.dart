import 'package:flutter/material.dart' hide Category, Summary;
import 'package:intl/intl.dart';

import 'models.dart';

final _int = NumberFormat.decimalPattern('uk');
final _dec = NumberFormat('#,##0.##', 'uk');
final _dateFmt = DateFormat('dd.MM.yyyy', 'uk');

String fmtInt(num? v) => v == null ? '—' : _int.format(v.round());
String fmtDec(num? v) => v == null ? '—' : _dec.format(v);
String fmtUah(num? v) => v == null ? '—' : '${_int.format(v.round())} ₴';
String fmtMoney(num? v, String cur) => v == null ? '—' : '${_dec.format(v)} ${currencySymbols[cur] ?? cur}';
String fmtPct(num? v) => v == null ? '—' : '${NumberFormat('#,##0.#', 'uk').format(v)}%';
String fmtDate(DateTime? d) => d == null ? '—' : _dateFmt.format(d);

/// Короткий запис великих сум: 1,2 млн ₴, 45 тис ₴.
String fmtShortUah(num v) {
  final a = v.abs();
  if (a >= 1000000) return '${NumberFormat('#,##0.#', 'uk').format(v / 1000000)} млн';
  if (a >= 1000) return '${NumberFormat('#,##0', 'uk').format(v / 1000)} тис';
  return _int.format(v.round());
}

Color colorFromHex(String? hex, [Color fallback = const Color(0xFF9E9E9E)]) {
  if (hex == null) return fallback;
  final h = hex.replaceAll('#', '');
  final v = int.tryParse(h.length == 6 ? 'FF$h' : h, radix: 16);
  return v == null ? fallback : Color(v);
}

double? parseAmount(String s) {
  final t = s.trim().replaceAll(RegExp(r'[\s\u00a0\u202f]'), '').replaceAll(',', '.');
  if (t.isEmpty) return null;
  return double.tryParse(t);
}

String daysWord(int n) {
  final m10 = n % 10, m100 = n % 100;
  if (m10 == 1 && m100 != 11) return 'день';
  if (m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14)) return 'дні';
  return 'днів';
}

/// Число для поля вводу: без пробілів між тисячами, з комою.
String plainNum(double? v) {
  if (v == null) return '';
  var t = v.toStringAsFixed(2);
  if (t.endsWith('.00')) t = t.substring(0, t.length - 3);
  else if (t.endsWith('0')) t = t.substring(0, t.length - 1);
  return t.replaceAll('.', ',');
}
