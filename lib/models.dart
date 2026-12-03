double? toDouble(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString().replaceAll(',', '.').replaceAll(' ', ''));
}

DateTime? toDate(dynamic v) {
  if (v == null) return null;
  final d = DateTime.tryParse(v.toString());
  return d == null ? null : DateTime(d.year, d.month, d.day);
}

String? dateStr(DateTime? d) {
  if (d == null) return null;
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '${d.year.toString().padLeft(4, '0')}-$m-$day';
}

const kinds = ['card', 'cash', 'deposit', 'ovdp', 'other'];
const kindLabels = {
  'card': 'Картка / рахунок',
  'cash': 'Готівка',
  'deposit': 'Депозит',
  'ovdp': 'ОВДП',
  'other': 'Інше',
};

const currencies = ['UAH', 'USD', 'EUR', 'PLN', 'GBP', 'CHF'];
const currencySymbols = {
  'UAH': '₴',
  'USD': r'$',
  'EUR': '€',
  'PLN': 'zł',
  'GBP': '£',
  'CHF': 'CHF',
};

/// Кольори для категорій (hex без #).
const palette = [
  '2E7D6B', '3B6FD8', 'D9822B', '8E5BD6', 'C2456B',
  '2A9DB0', '7A9A2E', 'B5651D', '5C6B7A', 'D4A017',
];

class Category {
  final String id;
  final String name;
  final String? color;
  final double? goalAmount;
  final String goalCurrency;
  final int sort;

  Category({
    required this.id,
    required this.name,
    this.color,
    this.goalAmount,
    this.goalCurrency = 'UAH',
    this.sort = 0,
  });

  factory Category.fromJson(Map<String, dynamic> j) => Category(
        id: j['id'].toString(),
        name: (j['name'] ?? '').toString(),
        color: j['color']?.toString(),
        goalAmount: toDouble(j['goal_amount']),
        goalCurrency: (j['goal_currency'] ?? 'UAH').toString(),
        sort: (j['sort'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'color': color,
        'goal_amount': goalAmount,
        'goal_currency': goalCurrency,
        'sort': sort,
      };
}

class Position {
  final String id;
  final String? categoryId;
  final String kind;
  final String name;
  final String? place;
  final String currency;
  final double amount;
  final double? rate;
  final DateTime? start;
  final DateTime? end;
  final String? note;

  Position({
    required this.id,
    this.categoryId,
    required this.kind,
    required this.name,
    this.place,
    required this.currency,
    required this.amount,
    this.rate,
    this.start,
    this.end,
    this.note,
  });

  bool get hasYield => kind == 'deposit' || kind == 'ovdp';

  factory Position.fromJson(Map<String, dynamic> j) => Position(
        id: j['id'].toString(),
        categoryId: j['category_id']?.toString(),
        kind: (j['kind'] ?? 'other').toString(),
        name: (j['name'] ?? '').toString(),
        place: j['place']?.toString(),
        currency: (j['currency'] ?? 'UAH').toString(),
        amount: toDouble(j['amount']) ?? 0,
        rate: toDouble(j['rate']),
        start: toDate(j['start_date']),
        end: toDate(j['end_date']),
        note: j['note']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'category_id': categoryId,
        'kind': kind,
        'name': name,
        'place': place,
        'currency': currency,
        'amount': amount,
        'rate': rate,
        'start_date': dateStr(start),
        'end_date': dateStr(end),
        'note': note,
      };
}

class Snapshot {
  final DateTime day;
  final double totalUah;
  Snapshot(this.day, this.totalUah);

  factory Snapshot.fromJson(Map<String, dynamic> j) =>
      Snapshot(toDate(j['day'])!, toDouble(j['total_uah']) ?? 0);

  Map<String, dynamic> toJson() => {'day': dateStr(day), 'total_uah': totalUah};
}
