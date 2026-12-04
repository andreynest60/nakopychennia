import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart' hide Category, Summary;
import 'package:intl/intl.dart' show DateFormat, NumberFormat;

import '../calc.dart';
import '../format.dart';
import '../models.dart';
import '../state.dart';
import '../timeline.dart';
import '../ui.dart';
import 'position_form.dart';

/// Головний екран — копія дашборда «Мої накопичення».
class OverviewScreen extends StatelessWidget {
  final AppState state;
  const OverviewScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state.summary;

    if (state.positions.isEmpty && !state.loading) {
      return PageBody(
        onRefresh: state.refresh,
        children: [
          if (state.error != null) _Notice(text: state.error!, icon: Icons.cloud_off, color: Palette.bad),
          const SizedBox(height: 70),
          Text('Мої накопичення', textAlign: TextAlign.center, style: serif(34, color: context.fg)),
          const SizedBox(height: 12),
          Text(
            'Тут поки порожньо. Додай першу позицію: гроші на картці, готівку, депозит чи ОВДП.',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.muted, height: 1.5, fontSize: 15),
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
    final soon = s.upcoming.where((i) => i.daysLeft! <= 14).toList();

    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 820;
      final kindSection = _Section(
        title: 'Де лежать гроші',
        subtitle: 'Сума в гривні та частка від усіх накопичень.',
        child: _KindBars(summary: s, wide: wide),
      );
      final currencySection = _Section(
        title: 'У якій валюті',
        subtitle: 'Сума у валюті, в гривні та частка.',
        child: _CurrencyBars(summary: s, wide: wide),
      );
      return PageBody(
        onRefresh: state.refresh,
        padding: EdgeInsets.fromLTRB(wide ? 32 : 16, 8, wide ? 32 : 16, 100),
        children: [
          if (state.error != null) _Notice(text: state.error!, icon: Icons.cloud_off, color: Palette.bad),
          _Header(summary: s, state: state),
          for (final i in soon)
            _Notice(
              text: '${i.p.name}: погашення ${i.daysLeft == 0 ? 'сьогодні' : 'через ${i.daysLeft} ${daysWord(i.daysLeft!)}'}'
                  ' · ${fmtDate(i.p.end)} · ${fmtMoney(i.p.amount, i.p.currency)}',
              icon: Icons.event_available,
              color: Palette.orange,
              onTap: () => open(i),
            ),
          const SizedBox(height: 28),
          _Kpis(summary: s),
          const SizedBox(height: 40),
          if (wide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: kindSection),
                const SizedBox(width: 40),
                Expanded(child: currencySection),
              ],
            )
          else ...[
            kindSection,
            const SizedBox(height: 36),
            currencySection,
          ],
          if (state.categories.isNotEmpty) ...[
            const SizedBox(height: 40),
            _Section(
              title: 'За категоріями',
              subtitle: 'Сума в гривні, частка й прогрес до цілі.',
              child: _CategoryBars(state: state, summary: s, wide: wide),
            ),
          ],
          const SizedBox(height: 40),
          _Section(
            title: 'Календар депозитів і ОВДП',
            subtitle: 'Кожна смуга — від дати відкриття чи купівлі до погашення. Вертикальна лінія — сьогодні.',
            child: TimelineChart(items: s.items, onOpen: open),
          ),
          if (state.snapshots.length >= 2) ...[
            const SizedBox(height: 40),
            _Section(
              title: 'Як змінювалась сума',
              subtitle: 'Записується щодня, коли відкриваєш застосунок.',
              child: _GrowthChart(snapshots: state.snapshots),
            ),
          ],
          const SizedBox(height: 40),
          _Section(
            title: 'Усі позиції',
            subtitle: 'Дохід рахується як прості відсотки за весь строк: з депозитів віднято 23% податків, '
                'ОВДП податком не обкладаються. Натисни на рядок, щоб змінити.',
            child: _Table(summary: s, onOpen: open),
          ),
          const SizedBox(height: 28),
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 8),
              title: Text('Як рахуються цифри', style: TextStyle(fontSize: 13, color: context.muted)),
              children: [
                Text(
                  'Усі суми переводяться в гривні за офіційним курсом НБУ на дату, вказану вгорі. '
                  'Очікуваний дохід — прості відсотки: сума × ставка × кількість днів від відкриття до погашення / 365. '
                  'З відсотків за депозитами віднімається 23% (18% ПДФО і 5% військового збору), доходи за ОВДП від '
                  'податку звільнені. Для ОВДП, куплених дешевше чи дорожче номіналу, і для депозитів із капіталізацією '
                  'це наближена оцінка.',
                  style: TextStyle(fontSize: 13, color: context.muted, height: 1.5),
                ),
              ],
            ),
          ),
        ],
      );
    });
  }
}

class _Notice extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  const _Notice({required this.text, required this.icon, required this.color, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Panel(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        color: color.withAlpha(context.isDark ? 40 : 22),
        onTap: onTap,
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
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
    final r = state.rates;
    final next = s.upcoming.isEmpty ? null : s.upcoming.first;
    final strong = TextStyle(color: context.fg, fontWeight: FontWeight.w500);
    final body = TextStyle(fontSize: 17, height: 1.55, color: context.muted);
    final rate = NumberFormat('#,##0.0000', 'uk');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 18),
        Text('Мої накопичення', style: serif(36, color: context.fg)),
        const SizedBox(height: 16),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Text.rich(
            TextSpan(
              style: body,
              children: [
                const TextSpan(text: 'Разом у тебе '),
                TextSpan(text: fmtUah(s.totalUah), style: strong),
                if (s.totalUsd != null) ...[
                  const TextSpan(text: ', це приблизно '),
                  TextSpan(text: '\$${fmtInt(s.totalUsd)}', style: strong),
                ],
                const TextSpan(text: '. У валюті зберігається '),
                TextSpan(text: fmtPct(s.fxShare), style: strong),
                const TextSpan(text: ' накопичень.'),
              ],
            ),
          ),
        ),
        if (next != null) ...[
          const SizedBox(height: 10),
          Text.rich(
            TextSpan(
              style: body,
              children: [
                const TextSpan(text: 'Найближче погашення: '),
                TextSpan(text: next.p.name, style: strong),
                const TextSpan(text: ', '),
                TextSpan(text: fmtDate(next.p.end), style: strong),
                const TextSpan(text: ' (через '),
                TextSpan(text: fmtInt(next.daysLeft), style: strong),
                const TextSpan(text: ' дн.).'),
              ],
            ),
          ),
        ],
        const SizedBox(height: 10),
        Text(
          r == null
              ? 'Курс НБУ ще не завантажено.'
              : 'Перерахунок у гривні за офіційним курсом НБУ на ${fmtDate(r.date)}: '
                  '\$1 = ${rate.format(r.of('USD') ?? 0)} ₴, €1 = ${rate.format(r.of('EUR') ?? 0)} ₴.',
          style: TextStyle(fontSize: 13, color: context.muted),
        ),
        if (s.missingRates)
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text('Для частини валют немає курсу, їх не враховано в сумах у гривні.',
                style: TextStyle(fontSize: 12.5, color: Palette.bad)),
          ),
      ],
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
      ('Усього, в гривні', fmtUah(s.totalUah)),
      ('Усього, в доларах', s.totalUsd == null ? '—' : '\$${fmtInt(s.totalUsd)}'),
      ('Очікуваний чистий дохід до погашення', fmtUah(s.incomeUah)),
      ('Частка у валюті', fmtPct(s.fxShare)),
    ];
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth >= 760 ? 4 : 2;
      final gap = cols == 4 ? 18.0 : 12.0;
      final w = (c.maxWidth - (cols - 1) * gap) / cols;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final k in cards)
            SizedBox(
              width: w,
              child: Panel(
                padding: EdgeInsets.all(cols == 4 ? 22 : 16),
                child: SizedBox(
                  height: cols == 4 ? 110 : 92,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(k.$1, maxLines: 2, style: TextStyle(fontSize: 14, color: context.muted, height: 1.35)),
                      const SizedBox(height: 10),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(k.$2, style: serif(cols == 4 ? 40 : 30, color: context.fg)),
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

class _Section extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;
  const _Section({required this.title, required this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w500, color: context.fg)),
        const SizedBox(height: 8),
        Text(subtitle, style: TextStyle(fontSize: 14, color: context.muted, height: 1.4)),
        const SizedBox(height: 18),
        child,
      ],
    );
  }
}

/// Рядок як на дашборді: назва | смужка | [сума у валюті] сума ₴ частка.
class _DashBar extends StatelessWidget {
  final String label;
  final double fraction;
  final Color color;
  final String? pre;
  final String value;
  final String share;
  final bool wide;
  const _DashBar({
    required this.label,
    required this.fraction,
    required this.color,
    this.pre,
    required this.value,
    required this.share,
    required this.wide,
  });

  @override
  Widget build(BuildContext context) {
    final numStyle = TextStyle(fontSize: 15, color: context.fg, fontFeatures: tabular);
    final mutedStyle = TextStyle(fontSize: 15, color: context.muted, fontFeatures: tabular);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: wide ? 150 : 104,
            child: Text(label, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, color: context.fg)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: Stack(
                children: [
                  Container(height: 15, color: context.track),
                  FractionallySizedBox(
                    widthFactor: fraction.clamp(0.0, 1.0),
                    child: Container(height: 15, color: color),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          if (pre != null && pre!.isNotEmpty) ...[Text(pre!, style: mutedStyle), const SizedBox(width: 8)],
          Text(value, style: numStyle),
          const SizedBox(width: 8),
          Text(share, style: mutedStyle),
        ],
      ),
    );
  }
}

class _KindBars extends StatelessWidget {
  final Summary summary;
  final bool wide;
  const _KindBars({required this.summary, required this.wide});

  @override
  Widget build(BuildContext context) {
    final rows = summary.byKind;
    if (rows.isEmpty) return Text('—', style: TextStyle(color: context.muted));
    final max = rows.map((r) => r.uah).reduce((a, b) => a > b ? a : b);
    return Column(
      children: [
        for (final r in rows)
          _DashBar(
            label: r.label,
            fraction: max > 0 ? r.uah / max : 0,
            color: kindColor(r.key),
            value: fmtUah(r.uah),
            share: fmtPct(r.share),
            wide: wide,
          ),
      ],
    );
  }
}

class _CurrencyBars extends StatelessWidget {
  final Summary summary;
  final bool wide;
  const _CurrencyBars({required this.summary, required this.wide});

  @override
  Widget build(BuildContext context) {
    final rows = summary.byCurrency;
    if (rows.isEmpty) return Text('—', style: TextStyle(color: context.muted));
    final max = rows.map((r) => r.uah).reduce((a, b) => a > b ? a : b);
    return Column(
      children: [
        for (final r in rows)
          _DashBar(
            label: r.key,
            fraction: max > 0 ? r.uah / max : 0,
            color: r.key == 'UAH' ? seriesColors[0] : seriesColors[1],
            pre: r.key == 'UAH' ? null : fmtMoney(r.amount, r.key),
            value: fmtUah(r.uah),
            share: fmtPct(r.share),
            wide: wide,
          ),
      ],
    );
  }
}

class _CategoryBars extends StatelessWidget {
  final AppState state;
  final Summary summary;
  final bool wide;
  const _CategoryBars({required this.state, required this.summary, required this.wide});

  @override
  Widget build(BuildContext context) {
    final rows = summary.byCategory;
    if (rows.isEmpty) return Text('—', style: TextStyle(color: context.muted));
    final max = rows.map((r) => r.uah).reduce((a, b) => a > b ? a : b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final r in rows)
          Builder(builder: (context) {
            final cat = state.categoryById(r.key);
            double? goalUah;
            if (cat?.goalAmount != null) {
              goalUah = cat!.goalCurrency == 'UAH' ? cat.goalAmount : state.rates?.toUah(cat.goalAmount!, cat.goalCurrency);
            }
            final g = goalUah;
            final hasGoal = g != null && g > 0;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _DashBar(
                  label: r.label,
                  fraction: hasGoal ? r.uah / g : (max > 0 ? r.uah / max : 0),
                  color: colorFromHex(r.color),
                  pre: hasGoal ? 'з ${fmtMoney(cat!.goalAmount, cat.goalCurrency)}' : null,
                  value: fmtUah(r.uah),
                  share: fmtPct(r.share),
                  wide: wide,
                ),
                if (hasGoal)
                  Padding(
                    padding: EdgeInsets.only(left: (wide ? 150 : 104) + 12, bottom: 4),
                    child: Text(
                      r.uah >= g
                          ? 'Ціль досягнуто'
                          : 'Ціль: зібрано ${fmtPct(r.uah / g * 100)}, лишилось ${fmtUah(g - r.uah)}',
                      style: TextStyle(fontSize: 12.5, color: r.uah >= g ? Palette.good : context.muted),
                    ),
                  ),
              ],
            );
          }),
      ],
    );
  }
}

class _Table extends StatelessWidget {
  final Summary summary;
  final void Function(PosCalc) onOpen;
  const _Table({required this.summary, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final rows = summary.items.toList()
      ..sort((a, b) {
        final k = kinds.indexOf(a.p.kind).compareTo(kinds.indexOf(b.p.kind));
        return k != 0 ? k : (b.uah ?? 0).compareTo(a.uah ?? 0);
      });
    final head = TextStyle(fontSize: 13, color: context.muted, fontWeight: FontWeight.w500);
    final cell = TextStyle(fontSize: 13.5, color: context.fg, fontFeatures: tabular);
    DataColumn col(String t, {bool num = false}) => DataColumn(label: Text(t, style: head), numeric: num);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        showCheckboxColumn: false,
        columnSpacing: 22,
        horizontalMargin: 0,
        headingRowHeight: 38,
        dataRowMinHeight: 40,
        dataRowMaxHeight: 44,
        dividerThickness: 1,
        columns: [
          col('Назва'),
          col('Тип'),
          col('Де'),
          col('Сума', num: true),
          col('≈ в гривні', num: true),
          col('Ставка', num: true),
          col('Погашення', num: true),
          col('Днів', num: true),
          col('Чистий дохід', num: true),
        ],
        rows: [
          for (final r in rows)
            DataRow(
              onSelectChanged: (_) => onOpen(r),
              cells: [
                DataCell(Text(r.p.name, style: cell)),
                DataCell(Text(kindLabels[r.p.kind] ?? r.p.kind, style: cell)),
                DataCell(Text(r.p.place?.isNotEmpty == true ? r.p.place! : '—', style: cell)),
                DataCell(Text(fmtMoney(r.p.amount, r.p.currency), style: cell)),
                DataCell(Text(fmtUah(r.uah), style: cell)),
                DataCell(Text(r.p.rate == null ? '—' : fmtPct(r.p.rate), style: cell)),
                DataCell(Text(r.p.end == null ? '—' : fmtDate(r.p.end), style: cell)),
                DataCell(Text(
                  r.daysLeft == null ? '—' : (r.daysLeft! < 0 ? 'погашено' : fmtInt(r.daysLeft)),
                  style: cell,
                )),
                DataCell(Text(r.incomeNetUah == null ? '—' : fmtUah(r.incomeNetUah), style: cell)),
              ],
            ),
        ],
      ),
    );
  }
}

class _GrowthChart extends StatelessWidget {
  final List<Snapshot> snapshots;
  const _GrowthChart({required this.snapshots});

  @override
  Widget build(BuildContext context) {
    const color = Color(0xFF4A86E8);
    final first = snapshots.first.day;
    final spots = [for (final s in snapshots) FlSpot(s.day.difference(first).inDays.toDouble(), s.totalUah)];
    final maxX = spots.last.x <= 0 ? 1.0 : spots.last.x;
    final dfmt = DateFormat('d MMM', 'uk');
    final labelStyle = TextStyle(fontSize: 11.5, color: context.muted);
    return SizedBox(
      height: 220,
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
