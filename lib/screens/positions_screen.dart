import 'package:flutter/material.dart' hide Category, Summary;

import '../calc.dart';
import '../format.dart';
import '../models.dart';
import '../state.dart';
import '../ui.dart';
import 'position_form.dart';

class PositionsScreen extends StatelessWidget {
  final AppState state;
  const PositionsScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state.summary;
    if (s.items.isEmpty) {
      return PageBody(
        onRefresh: state.refresh,
        children: [
          const SizedBox(height: 70),
          Text('Позицій ще немає', textAlign: TextAlign.center, style: serif(24, color: context.fg)),
          const SizedBox(height: 8),
          Text('Натисни «+ Позиція» внизу, щоб додати першу.',
              textAlign: TextAlign.center, style: TextStyle(color: context.muted)),
        ],
      );
    }

    final groups = <String, List<PosCalc>>{};
    for (final c in state.categories) {
      groups[c.id] = [];
    }
    groups[''] = [];
    for (final i in s.items) {
      final key = state.categoryById(i.p.categoryId) == null ? '' : i.p.categoryId!;
      groups[key]!.add(i);
    }

    return PageBody(
      onRefresh: state.refresh,
      children: [
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: Text('Позиції', style: serif(28, color: context.fg))),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('разом', style: TextStyle(fontSize: 11.5, color: context.muted)),
                Text(fmtUah(s.totalUah), style: serif(20, color: context.fg)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),
        for (final e in groups.entries)
          if (e.value.isNotEmpty) ...[
            _Group(
              title: e.key.isEmpty ? 'Без категорії' : state.categoryById(e.key)!.name,
              color: colorFromHex(e.key.isEmpty ? '9E9E9E' : state.categoryById(e.key)!.color),
              items: e.value..sort((a, b) => (b.uah ?? 0).compareTo(a.uah ?? 0)),
              total: s.totalUah,
              onTap: (i) => openPositionForm(context, state, existing: i.p),
            ),
            const SizedBox(height: 14),
          ],
      ],
    );
  }
}

class _Group extends StatelessWidget {
  final String title;
  final Color color;
  final List<PosCalc> items;
  final double total;
  final void Function(PosCalc) onTap;
  const _Group({required this.title, required this.color, required this.items, required this.total, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final sum = items.fold<double>(0, (a, i) => a + (i.uah ?? 0));
    return Panel(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Dot(color, size: 12),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(title, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: context.fg)),
                ),
                Text(fmtUah(sum), style: serif(17, color: context.fg)),
                const SizedBox(width: 8),
                Text(fmtPct(total > 0 ? sum / total * 100 : 0), style: TextStyle(fontSize: 12, color: context.muted)),
              ],
            ),
          ),
          for (var k = 0; k < items.length; k++) ...[
            const Divider(height: 1),
            _Row(item: items[k], onTap: () => onTap(items[k])),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final PosCalc item;
  final VoidCallback onTap;
  const _Row({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = item.p;
    final parts = <String>[
      kindLabels[p.kind] ?? p.kind,
      if (p.place != null && p.place!.isNotEmpty) p.place!,
      if (p.rate != null) fmtPct(p.rate),
    ];
    String? due;
    Color? dueColor;
    if (p.end != null && item.daysLeft != null) {
      if (item.daysLeft! < 0) {
        due = 'погашено ${fmtDate(p.end)}';
        dueColor = context.muted;
      } else {
        due = 'до ${fmtDate(p.end)} · ${fmtInt(item.daysLeft)} ${daysWord(item.daysLeft!)}';
        dueColor = item.daysLeft! <= 14 ? Palette.orange : context.muted;
      }
    }
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            KindIcon(p.kind, color: kindColor(p.kind)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.name, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, color: context.fg)),
                  const SizedBox(height: 2),
                  Text(parts.join(' · '), overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: context.muted)),
                  if (due != null) ...[
                    const SizedBox(height: 2),
                    Text(due, style: TextStyle(fontSize: 12, color: dueColor)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(fmtMoney(p.amount, p.currency), style: serif(17, color: context.fg)),
                if (p.currency != 'UAH')
                  Text('≈ ${fmtUah(item.uah)}', style: TextStyle(fontSize: 12, color: context.muted)),
                if (item.incomeNet != null && (item.daysLeft ?? -1) >= 0)
                  Text('+${fmtMoney(item.incomeNet, p.currency)}', style: const TextStyle(fontSize: 12, color: Palette.good)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
