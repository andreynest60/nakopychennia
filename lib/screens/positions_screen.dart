import 'package:flutter/material.dart' hide Category, Summary;

import '../calc.dart';
import '../format.dart';
import '../models.dart';
import '../state.dart';
import 'position_form.dart';

class PositionsScreen extends StatelessWidget {
  final AppState state;
  const PositionsScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = state.summary;
    if (s.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: state.refresh,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 60),
            Text('Позицій ще немає', textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            const Text('Натисни «+ Позиція» внизу, щоб додати першу.', textAlign: TextAlign.center),
          ],
        ),
      );
    }

    // Групуємо за категоріями в порядку категорій, «Без категорії» в кінці.
    final groups = <String, List<PosCalc>>{};
    for (final c in state.categories) {
      groups[c.id] = [];
    }
    groups[''] = [];
    for (final i in s.items) {
      final key = state.categoryById(i.p.categoryId) == null ? '' : i.p.categoryId!;
      groups[key]!.add(i);
    }

    return RefreshIndicator(
      onRefresh: state.refresh,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          for (final e in groups.entries)
            if (e.value.isNotEmpty) ...[
              _GroupHeader(
                title: e.key.isEmpty ? 'Без категорії' : state.categoryById(e.key)!.name,
                color: e.key.isEmpty ? null : state.categoryById(e.key)!.color,
                totalUah: e.value.fold<double>(0, (a, i) => a + (i.uah ?? 0)),
              ),
              for (final i in (e.value..sort((a, b) => (b.uah ?? 0).compareTo(a.uah ?? 0))))
                _PositionTile(item: i, onTap: () => openPositionForm(context, state, existing: i.p)),
            ],
        ],
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  final String title;
  final String? color;
  final double totalUah;
  const _GroupHeader({required this.title, required this.color, required this.totalUah});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 4),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: colorFromHex(color), shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(title, style: theme.textTheme.titleSmall)),
          Text(fmtUah(totalUah), style: theme.textTheme.titleSmall),
        ],
      ),
    );
  }
}

class _PositionTile extends StatelessWidget {
  final PosCalc item;
  final VoidCallback onTap;
  const _PositionTile({required this.item, required this.onTap});

  IconData get _icon {
    switch (item.p.kind) {
      case 'card':
        return Icons.credit_card;
      case 'cash':
        return Icons.payments_outlined;
      case 'deposit':
        return Icons.account_balance;
      case 'ovdp':
        return Icons.receipt_long;
      default:
        return Icons.category_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = item.p;
    final parts = <String>[
      kindLabels[p.kind] ?? p.kind,
      if (p.place != null && p.place!.isNotEmpty) p.place!,
      if (p.rate != null) fmtPct(p.rate),
      if (p.end != null)
        item.daysLeft! < 0 ? 'погашено ${fmtDate(p.end)}' : 'до ${fmtDate(p.end)} (${fmtInt(item.daysLeft)} дн.)',
    ];
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: theme.colorScheme.secondaryContainer,
        child: Icon(_icon, color: theme.colorScheme.onSecondaryContainer, size: 20),
      ),
      title: Text(p.name, overflow: TextOverflow.ellipsis),
      subtitle: Text(parts.join(' · '), maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(fmtMoney(p.amount, p.currency), style: theme.textTheme.bodyLarge),
          if (p.currency != 'UAH') Text('≈ ${fmtUah(item.uah)}', style: theme.textTheme.bodySmall),
        ],
      ),
      onTap: onTap,
    );
  }
}
