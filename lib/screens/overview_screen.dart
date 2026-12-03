import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart' hide Category, Summary;
import 'package:intl/intl.dart';

import '../calc.dart';
import '../format.dart';
import '../models.dart';
import '../state.dart';
import 'position_form.dart';

class OverviewScreen extends StatelessWidget {
  final AppState state;
  const OverviewScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = state.summary;
    final soon = s.upcoming.where((i) => i.daysLeft! <= 14).toList();

    if (state.positions.isEmpty && !state.loading) {
      return RefreshIndicator(
        onRefresh: state.refresh,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            if (state.error != null) _ErrorBanner(state.error!),
            const SizedBox(height: 60),
            Icon(Icons.savings_outlined, size: 64, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text('Поки що порожньо', textAlign: TextAlign.center, style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Додай першу позицію: гроші на картці, готівку, депозит чи ОВДП. Тут з’являться підсумки й графіки.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            Center(
              child: FilledButton.icon(
                onPressed: () => openPositionForm(context, state),
                icon: const Icon(Icons.add),
                label: const Text('Додати позицію'),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: state.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          if (state.error != null) _ErrorBanner(state.error!),
          for (final i in soon) _SoonBanner(item: i, onTap: () => openPositionForm(context, state, existing: i.p)),
          _Headline(summary: s),
          const SizedBox(height: 12),
          _Kpis(summary: s),
          const SizedBox(height: 6),
          _RatesLine(state: state),
          if (s.missingRates)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Для частини валют немає курсу, тож їх не враховано в гривневих сумах.',
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
              ),
            ),
          const SizedBox(height: 20),
          _Section(
            title: 'За категоріями',
            child: _CategoryBlock(state: state, summary: s),
          ),
          _Section(
            title: 'За валютами',
            child: _Bars(
              slices: s.byCurrency,
              colorOf: (sl, i) => _seriesColor(context, i),
              extra: (sl) => sl.key == 'UAH' ? null : fmtMoney(sl.amount, sl.key),
            ),
          ),
          _Section(
            title: 'За типом',
            child: _Bars(slices: s.byKind, colorOf: (sl, i) => _seriesColor(context, i)),
          ),
          if (state.snapshots.length >= 2)
            _Section(title: 'Як змінювалась сума', child: _GrowthChart(snapshots: state.snapshots)),
          if (s.upcoming.isNotEmpty)
            _Section(
              title: 'Погашення депозитів і ОВДП',
              child: Column(
                children: [
                  for (final i in s.upcoming)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: Text(i.p.name),
                      subtitle: Text(
                        '${fmtDate(i.p.end)} · через ${fmtInt(i.daysLeft)} ${daysWord(i.daysLeft!)}'
                        '${i.incomeNet != null ? ' · дохід ≈ ${fmtMoney(i.incomeNet, i.p.currency)}' : ''}',
                      ),
                      trailing: Text(fmtMoney(i.p.amount, i.p.currency)),
                      onTap: () => openPositionForm(context, state, existing: i.p),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Text(
            'Дохід — прості відсотки за весь строк. З депозитів віднято 23% податків (18% ПДФО + 5% військовий збір), '
            'ОВДП від податку звільнені. Для ОВДП не за номіналом і депозитів із капіталізацією це оцінка.',
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

Color _seriesColor(BuildContext context, int i) => colorFromHex(palette[i % palette.length]);

class _ErrorBanner extends StatelessWidget {
  final String text;
  const _ErrorBanner(this.text);

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Card(
      color: c.errorContainer,
      child: ListTile(
        leading: Icon(Icons.cloud_off, color: c.onErrorContainer),
        title: Text(text, style: TextStyle(color: c.onErrorContainer)),
      ),
    );
  }
}

class _SoonBanner extends StatelessWidget {
  final PosCalc item;
  final VoidCallback onTap;
  const _SoonBanner({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final d = item.daysLeft!;
    final when = d == 0 ? 'сьогодні' : 'через $d ${daysWord(d)}';
    return Card(
      color: c.tertiaryContainer,
      child: ListTile(
        leading: Icon(Icons.event_available, color: c.onTertiaryContainer),
        title: Text('${item.p.name}: погашення $when', style: TextStyle(color: c.onTertiaryContainer)),
        subtitle: Text(
          '${fmtDate(item.p.end)} · ${fmtMoney(item.p.amount, item.p.currency)}',
          style: TextStyle(color: c.onTertiaryContainer),
        ),
        onTap: onTap,
      ),
    );
  }
}

class _Headline extends StatelessWidget {
  final Summary summary;
  const _Headline({required this.summary});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = summary;
    final top = s.byCategory.isNotEmpty ? s.byCategory.first : null;
    return Text.rich(
      TextSpan(
        style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        children: [
          const TextSpan(text: 'Разом у тебе '),
          TextSpan(text: fmtUah(s.totalUah), style: TextStyle(color: theme.colorScheme.onSurface, fontWeight: FontWeight.w600)),
          if (s.totalUsd != null) TextSpan(text: ' (≈ \$${fmtInt(s.totalUsd)})'),
          const TextSpan(text: '. У валюті — '),
          TextSpan(text: fmtPct(s.fxShare), style: TextStyle(color: theme.colorScheme.onSurface, fontWeight: FontWeight.w600)),
          if (top != null && top.uah > 0) ...[
            const TextSpan(text: '. Найбільше в категорії «'),
            TextSpan(text: top.label, style: TextStyle(color: theme.colorScheme.onSurface, fontWeight: FontWeight.w600)),
            TextSpan(text: '» (${fmtPct(top.share)})'),
          ],
          const TextSpan(text: '.'),
        ],
      ),
    );
  }
}

class _Kpis extends StatelessWidget {
  final Summary summary;
  const _Kpis({required this.summary});

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final cards = [
      ('Усього, ₴', fmtUah(s.totalUah)),
      ('Усього, \$', s.totalUsd == null ? '—' : '\$${fmtInt(s.totalUsd)}'),
      ('Чистий дохід до погашення', fmtUah(s.incomeUah)),
      ('Частка у валюті', fmtPct(s.fxShare)),
    ];
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth >= 720 ? 4 : 2;
      final w = (c.maxWidth - (cols - 1) * 10) / cols;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final k in cards)
            SizedBox(
              width: w,
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(k.$1, style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(k.$2, style: Theme.of(context).textTheme.headlineSmall),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    });
  }
}

class _RatesLine extends StatelessWidget {
  final AppState state;
  const _RatesLine({required this.state});

  @override
  Widget build(BuildContext context) {
    final r = state.rates;
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    if (r == null) return Text('Курс НБУ ще не завантажено.', style: style);
    final usd = r.of('USD'), eur = r.of('EUR');
    return Text(
      'Курс НБУ на ${fmtDate(r.date)}: \$1 = ${NumberFormat('0.00', 'uk').format(usd ?? 0)} ₴, '
      '€1 = ${NumberFormat('0.00', 'uk').format(eur ?? 0)} ₴',
      style: style,
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final Widget child;
  const _Section({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _CategoryBlock extends StatelessWidget {
  final AppState state;
  final Summary summary;
  const _CategoryBlock({required this.state, required this.summary});

  @override
  Widget build(BuildContext context) {
    final slices = summary.byCategory.where((s) => s.uah > 0).toList();
    final pie = SizedBox(
      height: 190,
      width: 190,
      child: slices.isEmpty
          ? const Center(child: Text('—'))
          : PieChart(
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 52,
                sections: [
                  for (final s in slices)
                    PieChartSectionData(
                      value: s.uah,
                      color: colorFromHex(s.color),
                      radius: 38,
                      title: s.share >= 8 ? '${s.share.round()}%' : '',
                      titleStyle: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                ],
              ),
            ),
    );
    final legend = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final s in summary.byCategory) _CategoryRow(state: state, slice: s),
      ],
    );
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth >= 560) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [pie, const SizedBox(width: 20), Expanded(child: legend)],
        );
      }
      return Column(children: [Center(child: pie), const SizedBox(height: 12), legend]);
    });
  }
}

class _CategoryRow extends StatelessWidget {
  final AppState state;
  final Slice slice;
  const _CategoryRow({required this.state, required this.slice});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cat = state.categoryById(slice.key);
    double? goalUah;
    if (cat?.goalAmount != null) {
      goalUah = state.rates?.toUah(cat!.goalAmount!, cat.goalCurrency) ?? (cat!.goalCurrency == 'UAH' ? cat.goalAmount : null);
    }
    final progress = goalUah == null || goalUah <= 0 ? null : (slice.uah / goalUah).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: colorFromHex(slice.color), shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(slice.label, overflow: TextOverflow.ellipsis)),
              Text(fmtUah(slice.uah), style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()])),
              const SizedBox(width: 8),
              SizedBox(
                width: 48,
                child: Text(fmtPct(slice.share), textAlign: TextAlign.right, style: theme.textTheme.bodySmall),
              ),
            ],
          ),
          if (progress != null) ...[
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                color: colorFromHex(slice.color),
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'Ціль: ${fmtMoney(cat!.goalAmount, cat.goalCurrency)} · зібрано ${fmtPct(progress * 100)}',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

class _Bars extends StatelessWidget {
  final List<Slice> slices;
  final Color Function(Slice, int) colorOf;
  final String? Function(Slice)? extra;
  const _Bars({required this.slices, required this.colorOf, this.extra});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (slices.isEmpty) return const Text('—');
    final max = slices.map((s) => s.uah).fold<double>(0, (a, b) => a > b ? a : b);
    return Column(
      children: [
        for (var i = 0; i < slices.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                SizedBox(width: 110, child: Text(slices[i].label, overflow: TextOverflow.ellipsis)),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: max > 0 ? slices[i].uah / max : 0,
                      minHeight: 12,
                      color: colorOf(slices[i], i),
                      backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(fmtUah(slices[i].uah)),
                    Text(
                      [if (extra?.call(slices[i]) != null) extra!(slices[i])!, fmtPct(slices[i].share)].join(' · '),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _GrowthChart extends StatelessWidget {
  final List<Snapshot> snapshots;
  const _GrowthChart({required this.snapshots});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.primary;
    final first = snapshots.first.day;
    final spots = [
      for (final s in snapshots) FlSpot(s.day.difference(first).inDays.toDouble(), s.totalUah),
    ];
    final maxX = spots.last.x <= 0 ? 1.0 : spots.last.x;
    final dfmt = DateFormat('d MMM', 'uk');
    final labelStyle = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return SizedBox(
      height: 200,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: maxX,
          gridData: const FlGridData(show: true, drawVerticalLine: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 56,
                getTitlesWidget: (v, meta) => Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Text(fmtShortUah(v), style: labelStyle, textAlign: TextAlign.right),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                interval: maxX / 3 < 1 ? 1 : maxX / 3,
                getTitlesWidget: (v, meta) => Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(dfmt.format(first.add(Duration(days: v.round()))), style: labelStyle),
                ),
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: false,
              color: color,
              barWidth: 2,
              dotData: FlDotData(show: spots.length < 20),
              belowBarData: BarAreaData(show: true, color: color.withAlpha(30)),
            ),
          ],
        ),
      ),
    );
  }
}
