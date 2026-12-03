import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart' hide Category, Summary;
import 'package:intl/intl.dart';

import '../calc.dart';
import '../format.dart';
import '../models.dart';
import '../state.dart';
import '../timeline.dart';
import '../ui.dart';
import 'position_form.dart';

class OverviewScreen extends StatelessWidget {
  final AppState state;
  const OverviewScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state.summary;
    final soon = s.upcoming.where((i) => i.daysLeft! <= 14).toList();

    if (state.positions.isEmpty && !state.loading) {
      return PageBody(
        onRefresh: state.refresh,
        children: [
          if (state.error != null) _Notice(text: state.error!, icon: Icons.cloud_off, bad: true),
          const SizedBox(height: 70),
          Icon(Icons.savings_outlined, size: 60, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 16),
          Text('Поки що порожньо', textAlign: TextAlign.center, style: serif(26, color: context.fg)),
          const SizedBox(height: 8),
          Text(
            'Додай першу позицію: гроші на картці, готівку, депозит чи ОВДП.\nТут з’являться підсумки й графіки.',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.muted, height: 1.45),
          ),
          const SizedBox(height: 22),
          Center(
            child: FilledButton.icon(
              onPressed: () => openPositionForm(context, state),
              icon: const Icon(Icons.add),
              label: const Text('Додати позицію'),
            ),
          ),
        ],
      );
    }

    void open(PosCalc i) => openPositionForm(context, state, existing: i.p);

    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 820;
      final categories = Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionTitle('Де лежать гроші', subtitle: 'За категоріями, у гривні'),
            _CategoryBlock(state: state, summary: s),
          ],
        ),
      );
      final currencies = Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionTitle('У якій валюті', subtitle: 'Сума у валюті, у гривні та частка'),
            _CurrencyBars(summary: s),
            const SizedBox(height: 18),
            const SectionTitle('За типом'),
            for (final k in s.byKind)
              BarRow(
                label: k.label,
                leading: Dot(kindColor(k.key)),
                color: kindColor(k.key),
                fraction: s.totalUah > 0 ? k.uah / s.totalUah : 0,
                value: fmtUah(k.uah),
                sub: fmtPct(k.share),
              ),
          ],
        ),
      );
      return PageBody(
        onRefresh: state.refresh,
        children: [
          if (state.error != null) _Notice(text: state.error!, icon: Icons.cloud_off, bad: true),
          for (final i in soon)
            _Notice(
              text: '${i.p.name}: погашення ${i.daysLeft == 0 ? 'сьогодні' : 'через ${i.daysLeft} ${daysWord(i.daysLeft!)}'}'
                  ' · ${fmtDate(i.p.end)} · ${fmtMoney(i.p.amount, i.p.currency)}',
              icon: Icons.event_available,
              onTap: () => open(i),
            ),
          _Header(summary: s, state: state),
          const SizedBox(height: 18),
          _Kpis(summary: s, onOpen: open),
          const SizedBox(height: 16),
          if (wide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 6, child: categories),
                const SizedBox(width: 16),
                Expanded(flex: 5, child: currencies),
              ],
            )
          else ...[
            categories,
            const SizedBox(height: 16),
            currencies,
          ],
          const SizedBox(height: 16),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionTitle(
                  'Календар депозитів і ОВДП',
                  subtitle: 'Смуга — від відкриття до погашення. Темніша частина вже минула.',
                ),
                TimelineChart(items: s.items, onOpen: open),
              ],
            ),
          ),
          if (state.snapshots.length >= 2) ...[
            const SizedBox(height: 16),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionTitle('Як змінювалась сума', subtitle: 'Записується щодня, коли відкриваєш застосунок'),
                  _GrowthChart(snapshots: state.snapshots),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          Text(
            'Дохід — прості відсотки за весь строк. З депозитів віднято 23% податків (18% ПДФО + 5% військовий збір), '
            'ОВДП від податку звільнені. Для ОВДП не за номіналом і депозитів із капіталізацією це оцінка.',
            style: TextStyle(fontSize: 12, color: context.muted, height: 1.45),
          ),
        ],
      );
    });
  }
}

class _Notice extends StatelessWidget {
  final String text;
  final IconData icon;
  final bool bad;
  final VoidCallback? onTap;
  const _Notice({required this.text, required this.icon, this.bad = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = bad ? Palette.bad : Palette.orange;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        color: c.withAlpha(context.isDark ? 40 : 22),
        onTap: onTap,
        child: Row(
          children: [
            Icon(icon, color: c, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: TextStyle(color: context.fg, fontSize: 13.5))),
            if (onTap != null) Icon(Icons.chevron_right, color: context.muted),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final Summary summary;
  final AppState state;
  const _Header({required this.summary, required this.state});

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final top = s.byCategory.isNotEmpty && s.byCategory.first.uah > 0 ? s.byCategory.first : null;
    final r = state.rates;
    final strong = TextStyle(color: context.fg, fontWeight: FontWeight.w600);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 6),
        Text('Мої накопичення', style: serif(30, color: context.fg)),
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(
            style: TextStyle(fontSize: 15, height: 1.5, color: context.muted),
            children: [
              const TextSpan(text: 'Разом у тебе '),
              TextSpan(text: fmtUah(s.totalUah), style: strong),
              if (s.totalUsd != null) ...[
                const TextSpan(text: ', це приблизно '),
                TextSpan(text: '\$${fmtInt(s.totalUsd)}', style: strong),
              ],
              const TextSpan(text: '. У валюті зберігається '),
              TextSpan(text: fmtPct(s.fxShare), style: strong),
              const TextSpan(text: ' накопичень'),
              if (top != null) ...[
                const TextSpan(text: ', найбільше — у категорії «'),
                TextSpan(text: top.label, style: strong),
                const TextSpan(text: '»'),
              ],
              const TextSpan(text: '.'),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          r == null
              ? 'Курс НБУ ще не завантажено.'
              : 'Курс НБУ на ${fmtDate(r.date)}: \$1 = ${NumberFormat('0.00', 'uk').format(r.of('USD') ?? 0)} ₴, '
                  '€1 = ${NumberFormat('0.00', 'uk').format(r.of('EUR') ?? 0)} ₴',
          style: TextStyle(fontSize: 12, color: context.muted),
        ),
        if (s.missingRates)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('Для частини валют немає курсу, їх не враховано в сумах у гривні.',
                style: const TextStyle(fontSize: 12, color: Palette.bad)),
          ),
      ],
    );
  }
}

class _Kpis extends StatelessWidget {
  final Summary summary;
  final void Function(PosCalc) onOpen;
  const _Kpis({required this.summary, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final next = s.upcoming.isEmpty ? null : s.upcoming.first;
    final cards = <Widget>[
      _Kpi(label: 'Усього, в гривні', value: fmtUah(s.totalUah)),
      _Kpi(label: 'Усього, в доларах', value: s.totalUsd == null ? '—' : '\$${fmtInt(s.totalUsd)}'),
      _Kpi(
        label: 'Очікуваний чистий дохід',
        value: fmtUah(s.incomeUah),
        note: 'до погашення депозитів і ОВДП',
        valueColor: s.incomeUah > 0 ? Palette.good : null,
      ),
      _Kpi(
        label: 'Найближче погашення',
        value: next == null ? '—' : '${fmtInt(next.daysLeft)} ${daysWord(next.daysLeft!)}',
        note: next == null ? 'немає депозитів чи ОВДП з датою' : '${next.p.name} · ${fmtDate(next.p.end)}',
        onTap: next == null ? null : () => onOpen(next),
      ),
    ];
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth >= 760 ? 4 : 2;
      const gap = 12.0;
      final w = (c.maxWidth - (cols - 1) * gap) / cols;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [for (final k in cards) SizedBox(width: w, child: k)],
      );
    });
  }
}

class _Kpi extends StatelessWidget {
  final String label;
  final String value;
  final String? note;
  final Color? valueColor;
  final VoidCallback? onTap;
  const _Kpi({required this.label, required this.value, this.note, this.valueColor, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: SizedBox(
        height: 96,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 12.5, color: context.muted)),
            const Spacer(),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: serif(28, color: valueColor ?? context.fg)),
            ),
            if (note != null) ...[
              const SizedBox(height: 4),
              Text(note!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: context.muted)),
            ],
          ],
        ),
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
    final donut = SizedBox(
      height: 200,
      width: 200,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (slices.isEmpty)
            Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: context.track, width: 26)),
            )
          else
            PieChart(
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 64,
                startDegreeOffset: -90,
                sections: [
                  for (final s in slices)
                    PieChartSectionData(value: s.uah, color: colorFromHex(s.color), radius: 26, showTitle: false),
                ],
              ),
            ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('усього', style: TextStyle(fontSize: 11.5, color: context.muted)),
              const SizedBox(height: 2),
              Text(fmtShortUah(summary.totalUah), style: serif(22, color: context.fg)),
              Text('₴', style: TextStyle(fontSize: 11.5, color: context.muted)),
            ],
          ),
        ],
      ),
    );
    final legend = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (summary.byCategory.isEmpty)
          Text('Створи категорії й розклади по них позиції.', style: TextStyle(color: context.muted)),
        for (final s in summary.byCategory) _CategoryRow(state: state, slice: s, total: summary.totalUah),
      ],
    );
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth >= 520) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [donut, const SizedBox(width: 24), Expanded(child: legend)],
        );
      }
      return Column(children: [Center(child: donut), const SizedBox(height: 14), legend]);
    });
  }
}

class _CategoryRow extends StatelessWidget {
  final AppState state;
  final Slice slice;
  final double total;
  const _CategoryRow({required this.state, required this.slice, required this.total});

  @override
  Widget build(BuildContext context) {
    final cat = state.categoryById(slice.key);
    double? goalUah;
    if (cat?.goalAmount != null) {
      goalUah = cat!.goalCurrency == 'UAH' ? cat.goalAmount : state.rates?.toUah(cat.goalAmount!, cat.goalCurrency);
    }
    final color = colorFromHex(slice.color);
    if (goalUah == null || goalUah <= 0) {
      return BarRow(
        label: slice.label,
        leading: Dot(color),
        color: color,
        fraction: total > 0 ? slice.uah / total : 0,
        value: fmtUah(slice.uah),
        sub: fmtPct(slice.share),
      );
    }
    final progress = slice.uah / goalUah;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BarRow(
            label: slice.label,
            leading: Dot(color),
            color: color,
            fraction: progress,
            value: fmtUah(slice.uah),
            sub: 'з ${fmtMoney(cat!.goalAmount, cat.goalCurrency)}',
          ),
          Text(
            progress >= 1 ? 'Ціль досягнуто 🎉' : 'Ціль: зібрано ${fmtPct(progress * 100)}, лишилось ${fmtUah(goalUah - slice.uah)}',
            style: TextStyle(fontSize: 11.5, color: progress >= 1 ? Palette.good : context.muted),
          ),
        ],
      ),
    );
  }
}

class _CurrencyBars extends StatelessWidget {
  final Summary summary;
  const _CurrencyBars({required this.summary});

  static const _colors = [Color(0xFF1F6B57), Color(0xFF3B6FD8), Color(0xFFD9822B), Color(0xFF8E5BD6), Color(0xFFC2456B), Color(0xFF2A9DB0)];

  @override
  Widget build(BuildContext context) {
    final s = summary;
    if (s.byCurrency.isEmpty) return const Text('—');
    return Column(
      children: [
        // Одна смуга, поділена між валютами.
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 14,
            child: Row(
              children: [
                for (var i = 0; i < s.byCurrency.length; i++)
                  if (s.byCurrency[i].uah > 0)
                    Expanded(
                      flex: (s.byCurrency[i].uah * 1000 / (s.totalUah == 0 ? 1 : s.totalUah)).round().clamp(1, 1000000),
                      child: Container(color: _colors[i % _colors.length]),
                    ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < s.byCurrency.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                Dot(_colors[i % _colors.length]),
                const SizedBox(width: 8),
                SizedBox(
                  width: 44,
                  child: Text(s.byCurrency[i].key, style: TextStyle(fontWeight: FontWeight.w600, color: context.fg)),
                ),
                Expanded(
                  child: Text(
                    s.byCurrency[i].key == 'UAH' ? '' : fmtMoney(s.byCurrency[i].amount, s.byCurrency[i].key),
                    style: TextStyle(color: context.muted, fontFeatures: tabular),
                  ),
                ),
                Text(fmtUah(s.byCurrency[i].uah), style: TextStyle(color: context.fg, fontFeatures: tabular)),
                const SizedBox(width: 8),
                SizedBox(
                  width: 48,
                  child: Text(fmtPct(s.byCurrency[i].share),
                      textAlign: TextAlign.right, style: TextStyle(fontSize: 12.5, color: context.muted)),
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
    final color = Theme.of(context).colorScheme.primary;
    final first = snapshots.first.day;
    final spots = [for (final s in snapshots) FlSpot(s.day.difference(first).inDays.toDouble(), s.totalUah)];
    final maxX = spots.last.x <= 0 ? 1.0 : spots.last.x;
    final dfmt = DateFormat('d MMM', 'uk');
    final labelStyle = TextStyle(fontSize: 11, color: context.muted);
    return SizedBox(
      height: 200,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: maxX,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(color: context.border, strokeWidth: 1),
          ),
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
              barWidth: 2.5,
              dotData: FlDotData(show: spots.length < 20),
              belowBarData: BarAreaData(show: true, color: color.withAlpha(30)),
            ),
          ],
        ),
      ),
    );
  }
}
