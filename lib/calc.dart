import 'models.dart';
import 'rates.dart';

/// Податок на відсотки за депозитом: 18% ПДФО + 5% військовий збір.
const depositTax = 0.23;

DateTime today() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

class PosCalc {
  final Position p;
  final double? uah;
  final int? daysLeft;

  /// Очікуваний чистий дохід до погашення у валюті позиції (прості відсотки).
  final double? incomeNet;
  final double? incomeNetUah;

  PosCalc(this.p, this.uah, this.daysLeft, this.incomeNet, this.incomeNetUah);
}

PosCalc calcPosition(Position p, Rates? rates) {
  final uah = rates?.toUah(p.amount, p.currency);
  final t = today();
  final daysLeft = p.end?.difference(t).inDays;
  double? net;
  if (p.hasYield && p.rate != null && p.start != null && p.end != null && p.end!.isAfter(p.start!)) {
    final days = p.end!.difference(p.start!).inDays;
    final gross = p.amount * p.rate! / 100 * days / 365;
    net = gross * (p.kind == 'deposit' ? 1 - depositTax : 1);
  }
  final netUah = net == null ? null : rates?.toUah(net, p.currency);
  return PosCalc(p, uah, daysLeft, net, netUah);
}

class Slice {
  final String key;
  final String label;
  final String? color;
  final double uah;
  final double amount;
  final double share;
  Slice(this.key, this.label, this.color, this.uah, this.amount, this.share);
}

class Summary {
  final List<PosCalc> items;
  final double totalUah;
  final double? totalUsd;
  final double fxShare;
  final double incomeUah;
  final List<Slice> byCategory;
  final List<Slice> byCurrency;
  final List<Slice> byKind;
  final List<PosCalc> upcoming;
  final bool missingRates;

  Summary({
    required this.items,
    required this.totalUah,
    required this.totalUsd,
    required this.fxShare,
    required this.incomeUah,
    required this.byCategory,
    required this.byCurrency,
    required this.byKind,
    required this.upcoming,
    required this.missingRates,
  });
}

Summary summarize(List<Position> positions, List<Category> categories, Rates? rates) {
  final items = positions.map((p) => calcPosition(p, rates)).toList();
  final total = items.fold<double>(0, (s, i) => s + (i.uah ?? 0));
  final fx = items.where((i) => i.p.currency != 'UAH').fold<double>(0, (s, i) => s + (i.uah ?? 0));
  final income = items.fold<double>(0, (s, i) => s + (i.incomeNetUah ?? 0));
  final usd = rates?.of('USD');

  double share(double v) => total > 0 ? v / total * 100 : 0;

  final byCat = <Slice>[];
  for (final c in categories) {
    final rows = items.where((i) => i.p.categoryId == c.id);
    final v = rows.fold<double>(0, (s, i) => s + (i.uah ?? 0));
    byCat.add(Slice(c.id, c.name, c.color, v, v, share(v)));
  }
  final known = categories.map((c) => c.id).toSet();
  final none = items.where((i) => i.p.categoryId == null || !known.contains(i.p.categoryId));
  final noneV = none.fold<double>(0, (s, i) => s + (i.uah ?? 0));
  if (none.isNotEmpty) byCat.add(Slice('', 'Без категорії', '9E9E9E', noneV, noneV, share(noneV)));
  byCat.sort((a, b) => b.uah.compareTo(a.uah));

  final byCur = <Slice>[];
  for (final cur in {...items.map((i) => i.p.currency)}) {
    final rows = items.where((i) => i.p.currency == cur);
    final v = rows.fold<double>(0, (s, i) => s + (i.uah ?? 0));
    final a = rows.fold<double>(0, (s, i) => s + i.p.amount);
    byCur.add(Slice(cur, cur, null, v, a, share(v)));
  }
  byCur.sort((a, b) => b.uah.compareTo(a.uah));

  final byKind = <Slice>[];
  for (final k in kinds) {
    final rows = items.where((i) => i.p.kind == k);
    if (rows.isEmpty) continue;
    final v = rows.fold<double>(0, (s, i) => s + (i.uah ?? 0));
    byKind.add(Slice(k, kindLabels[k]!, null, v, v, share(v)));
  }

  final upcoming = items.where((i) => i.daysLeft != null && i.daysLeft! >= 0).toList()
    ..sort((a, b) => a.daysLeft!.compareTo(b.daysLeft!));

  return Summary(
    items: items,
    totalUah: total,
    totalUsd: usd == null || usd == 0 ? null : total / usd,
    fxShare: share(fx),
    incomeUah: income,
    byCategory: byCat,
    byCurrency: byCur,
    byKind: byKind,
    upcoming: upcoming,
    missingRates: items.any((i) => i.uah == null),
  );
}
