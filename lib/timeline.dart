import 'package:flutter/material.dart' hide Category, Summary;
import 'package:intl/intl.dart' show DateFormat;

import 'calc.dart';
import 'format.dart';
import 'ui.dart';

/// Календар депозитів і ОВДП: смуга від відкриття до погашення, пунктир — сьогодні.
class TimelineChart extends StatefulWidget {
  final List<PosCalc> items;
  final void Function(PosCalc)? onOpen;
  const TimelineChart({super.key, required this.items, this.onOpen});

  @override
  State<TimelineChart> createState() => _TimelineChartState();
}

class _TimelineChartState extends State<TimelineChart> {
  int? selected;

  List<PosCalc> get rows {
    final r = widget.items.where((i) => i.p.start != null && i.p.end != null && i.p.end!.isAfter(i.p.start!)).toList()
      ..sort((a, b) => a.p.end!.compareTo(b.p.end!));
    return r;
  }

  @override
  Widget build(BuildContext context) {
    final r = rows;
    if (r.isEmpty) {
      return Text(
        'Тут з’являться депозити й ОВДП, коли вкажеш для них дати відкриття та погашення.',
        style: TextStyle(color: context.muted, fontSize: 13),
      );
    }
    const rowH = 34.0, top = 22.0, bottom = 26.0;
    final height = top + bottom + r.length * rowH;
    final sel = selected != null && selected! < r.length ? r[selected!] : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(builder: (context, c) {
          final labelW = (c.maxWidth * 0.34).clamp(90.0, 220.0);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) {
              final i = ((d.localPosition.dy - top) / rowH).floor();
              if (i >= 0 && i < r.length) setState(() => selected = selected == i ? null : i);
            },
            child: CustomPaint(
              size: Size(c.maxWidth, height),
              painter: _TimelinePainter(
                rows: r,
                labelW: labelW,
                rowH: rowH,
                top: top,
                bottom: bottom,
                selected: selected,
                fg: context.fg,
                muted: context.muted,
                grid: context.border,
                track: context.track,
              ),
            ),
          );
        }),
        const SizedBox(height: 6),
        if (sel != null)
          Panel(
            padding: const EdgeInsets.all(14),
            color: context.bg,
            onTap: widget.onOpen == null ? null : () => widget.onOpen!(sel),
            child: Row(
              children: [
                KindIcon(sel.p.kind, color: kindColor(sel.p.kind)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(sel.p.name, style: TextStyle(fontWeight: FontWeight.w600, color: context.fg)),
                      const SizedBox(height: 2),
                      Text(
                        [
                          '${fmtDate(sel.p.start)} – ${fmtDate(sel.p.end)}',
                          if (sel.p.rate != null) fmtPct(sel.p.rate),
                          if (sel.daysLeft != null)
                            sel.daysLeft! < 0 ? 'погашено' : 'ще ${fmtInt(sel.daysLeft)} ${daysWord(sel.daysLeft!)}',
                        ].join(' · '),
                        style: TextStyle(fontSize: 12.5, color: context.muted),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(fmtMoney(sel.p.amount, sel.p.currency), style: serif(17, color: context.fg)),
                    if (sel.incomeNet != null)
                      Text('+${fmtMoney(sel.incomeNet, sel.p.currency)} дохід',
                          style: const TextStyle(fontSize: 12, color: Palette.good)),
                  ],
                ),
              ],
            ),
          )
        else
          Text('Натисни на смугу, щоб побачити деталі.', style: TextStyle(fontSize: 12, color: context.muted)),
      ],
    );
  }
}

class _TimelinePainter extends CustomPainter {
  final List<PosCalc> rows;
  final double labelW, rowH, top, bottom;
  final int? selected;
  final Color fg, muted, grid, track;

  _TimelinePainter({
    required this.rows,
    required this.labelW,
    required this.rowH,
    required this.top,
    required this.bottom,
    required this.selected,
    required this.fg,
    required this.muted,
    required this.grid,
    required this.track,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var start = rows.map((r) => r.p.start!).reduce((a, b) => a.isBefore(b) ? a : b);
    var end = rows.map((r) => r.p.end!).reduce((a, b) => a.isAfter(b) ? a : b);
    if (today.isBefore(start)) start = today;
    if (today.isAfter(end)) end = today;
    // Вирівнюємо до початку місяців.
    start = DateTime(start.year, start.month, 1);
    end = DateTime(end.year, end.month + 1, 1);
    final x0 = labelW + 8, x1 = size.width - 6;
    final span = end.difference(start).inDays.toDouble();
    double x(DateTime d) => x0 + (d.difference(start).inDays / span) * (x1 - x0);

    // Сітка по місяцях і підписи.
    final months = <DateTime>[];
    for (var m = start; !m.isAfter(end); m = DateTime(m.year, m.month + 1, 1)) {
      months.add(m);
    }
    final step = ((months.length * 52) / (x1 - x0)).ceil().clamp(1, 12);
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    final mfmt = DateFormat('LLL yy', 'uk');
    for (var i = 0; i < months.length; i++) {
      final mx = x(months[i]);
      canvas.drawLine(Offset(mx, top - 4), Offset(mx, size.height - bottom), gridPaint);
      if (i % step == 0 && i < months.length - 1) {
        _text(canvas, mfmt.format(months[i]), Offset(mx + 3, size.height - bottom + 6), muted, 10.5);
      }
    }

    for (var i = 0; i < rows.length; i++) {
      final r = rows[i];
      final cy = top + i * rowH + rowH / 2;
      final isSel = selected == i;
      // Підпис ліворуч.
      _text(canvas, r.p.name, Offset(0, cy - 8), isSel ? fg : fg.withAlpha(220), 12.5,
          maxWidth: labelW, weight: isSel ? FontWeight.w600 : FontWeight.w400);
      // Смуга.
      final c = kindColor(r.p.kind);
      final bx0 = x(r.p.start!), bx1 = x(r.p.end!);
      final rect = RRect.fromLTRBR(bx0, cy - 8, bx1 < bx0 + 4 ? bx0 + 4 : bx1, cy + 8, const Radius.circular(5));
      canvas.drawRRect(rect, Paint()..color = c.withAlpha(isSel || selected == null ? 255 : 110));
      // Пройдена частина — темніша.
      if (today.isAfter(r.p.start!) && today.isBefore(r.p.end!)) {
        final passed = RRect.fromLTRBR(bx0, cy - 8, x(today), cy + 8, const Radius.circular(5));
        canvas.drawRRect(passed, Paint()..color = Colors.black.withAlpha(35));
      }
    }

    // Сьогодні.
    final tx = x(today);
    final dash = Paint()
      ..color = fg.withAlpha(150)
      ..strokeWidth = 1.2;
    for (var y = top - 6; y < size.height - bottom; y += 6) {
      canvas.drawLine(Offset(tx, y), Offset(tx, y + 3), dash);
    }
    _text(canvas, 'сьогодні', Offset(tx - 22, 2), fg, 10.5, weight: FontWeight.w600);
  }

  void _text(Canvas canvas, String s, Offset at, Color color, double size,
      {double? maxWidth, FontWeight weight = FontWeight.w400}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: TextStyle(color: color, fontSize: size, fontWeight: weight)),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth ?? 200);
    tp.paint(canvas, at);
  }

  @override
  bool shouldRepaint(covariant _TimelinePainter old) =>
      old.rows != rows || old.selected != selected || old.fg != fg || old.labelW != labelW;
}
