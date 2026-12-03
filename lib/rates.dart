import 'dart:convert';

import 'package:http/http.dart' as http;

/// Офіційні курси НБУ: скільки гривень коштує одиниця валюти.
class Rates {
  final Map<String, double> byCode;
  final DateTime? date;

  Rates(this.byCode, this.date);

  double? of(String code) => code == 'UAH' ? 1 : byCode[code];

  double? toUah(double amount, String code) {
    final r = of(code);
    return r == null ? null : amount * r;
  }

  Map<String, dynamic> toJson() => {
        'rates': byCode,
        'date': date?.toIso8601String(),
      };

  static Rates? fromJson(Map<String, dynamic>? j) {
    if (j == null) return null;
    final raw = (j['rates'] as Map?) ?? {};
    final m = <String, double>{};
    raw.forEach((k, v) {
      if (v is num) m[k.toString()] = v.toDouble();
    });
    final d = j['date'] == null ? null : DateTime.tryParse(j['date'].toString());
    return Rates(m, d);
  }
}

/// Завантажує курси з відкритого API Нацбанку.
Future<Rates> fetchNbuRates() async {
  final uri = Uri.parse('https://bank.gov.ua/NBUStatService/v1/statdirectory/exchange?json');
  final res = await http.get(uri).timeout(const Duration(seconds: 15));
  if (res.statusCode != 200) {
    throw Exception('НБУ відповів кодом ${res.statusCode}');
  }
  final list = jsonDecode(utf8.decode(res.bodyBytes)) as List<dynamic>;
  final m = <String, double>{};
  DateTime? date;
  for (final item in list) {
    final cc = item['cc']?.toString();
    final rate = item['rate'];
    if (cc != null && rate is num) m[cc] = rate.toDouble();
    final ed = item['exchangedate']?.toString(); // формат 03.12.2026
    if (date == null && ed != null) {
      final p = ed.split('.');
      if (p.length == 3) {
        date = DateTime.tryParse('${p[2]}-${p[1]}-${p[0]}');
      }
    }
  }
  if (m.isEmpty) throw Exception('Порожня відповідь НБУ');
  return Rates(m, date);
}
