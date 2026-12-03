import 'package:flutter/material.dart' hide Category, Summary;

import '../format.dart';
import '../models.dart';
import '../calc.dart';
import '../state.dart';
import '../ui.dart';

Future<void> openCategoryForm(BuildContext context, AppState state, {Category? existing}) {
  return showDialog(
    context: context,
    builder: (_) => CategoryDialog(state: state, existing: existing),
  );
}

class CategoriesScreen extends StatelessWidget {
  final AppState state;
  const CategoriesScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state.summary;
    if (state.categories.isEmpty) {
      return PageBody(
        children: [
          const SizedBox(height: 70),
          Text('Категорій ще немає', textAlign: TextAlign.center, style: serif(24, color: context.fg)),
          const SizedBox(height: 10),
          Text(
            'Категорії — це твої «конверти»: подушка безпеки, гроші на машину, на відпустку. '
            'Для кожної можна задати ціль і стежити за прогресом.',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.muted, height: 1.45),
          ),
          const SizedBox(height: 22),
          Center(
            child: OutlinedButton(
              onPressed: state.loading
                  ? null
                  : () async {
                      try {
                        await state.addDefaultCategories();
                      } catch (_) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Не вдалося додати. Перевір інтернет.')),
                          );
                        }
                      }
                    },
              child: const Text('Додати стандартні: подушка, вільні гроші, на ціль'),
            ),
          ),
        ],
      );
    }
    return PageBody(
      children: [
        const SizedBox(height: 4),
        Text('Категорії', style: serif(28, color: context.fg)),
        const SizedBox(height: 4),
        Text('Натисни на категорію, щоб змінити назву, колір чи ціль.', style: TextStyle(fontSize: 13, color: context.muted)),
        const SizedBox(height: 14),
        LayoutBuilder(builder: (context, c) {
          final cols = c.maxWidth >= 760 ? 2 : 1;
          const gap = 12.0;
          final w = (c.maxWidth - (cols - 1) * gap) / cols;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final cat in state.categories)
                SizedBox(width: w, child: _CategoryCard(state: state, cat: cat, summary: s)),
            ],
          );
        }),
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final AppState state;
  final Category cat;
  final Summary summary;
  const _CategoryCard({required this.state, required this.cat, required this.summary});

  @override
  Widget build(BuildContext context) {
    final slice = summary.byCategory.where((x) => x.key == cat.id);
    final uah = slice.isEmpty ? 0.0 : slice.first.uah;
    final share = slice.isEmpty ? 0.0 : slice.first.share;
    final count = state.positions.where((p) => p.categoryId == cat.id).length;
    double? goalUah;
    if (cat.goalAmount != null) {
      goalUah = cat.goalCurrency == 'UAH' ? cat.goalAmount : state.rates?.toUah(cat.goalAmount!, cat.goalCurrency);
    }
    final color = colorFromHex(cat.color);
    final progress = goalUah == null || goalUah <= 0 ? null : uah / goalUah;
    return Panel(
      onTap: () => openCategoryForm(context, state, existing: cat),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: color.withAlpha(context.isDark ? 60 : 30), borderRadius: BorderRadius.circular(10)),
                child: Icon(Icons.label_rounded, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(cat.name, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: context.fg)),
                    Text('$count поз. · ${fmtPct(share)} від усього', style: TextStyle(fontSize: 12, color: context.muted)),
                  ],
                ),
              ),
              Text(fmtUah(uah), style: serif(20, color: context.fg)),
            ],
          ),
          if (progress != null) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: Stack(
                children: [
                  Container(height: 10, color: context.track),
                  FractionallySizedBox(
                    widthFactor: progress.clamp(0.0, 1.0),
                    child: Container(height: 10, color: color),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    progress >= 1 ? 'Ціль досягнуто 🎉' : 'Зібрано ${fmtPct(progress * 100)}',
                    style: TextStyle(fontSize: 12.5, color: progress >= 1 ? Palette.good : context.fg),
                  ),
                ),
                Text('ціль ${fmtMoney(cat.goalAmount, cat.goalCurrency)}', style: TextStyle(fontSize: 12.5, color: context.muted)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class CategoryDialog extends StatefulWidget {
  final AppState state;
  final Category? existing;
  const CategoryDialog({super.key, required this.state, this.existing});

  @override
  State<CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<CategoryDialog> {
  late final TextEditingController name;
  late final TextEditingController goal;
  late String color;
  late String goalCurrency;
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    final c = widget.existing;
    name = TextEditingController(text: c?.name ?? '');
    goal = TextEditingController(text: plainNum(c?.goalAmount));
    color = c?.color ?? palette[widget.state.categories.length % palette.length];
    goalCurrency = c?.goalCurrency ?? 'UAH';
  }

  @override
  void dispose() {
    name.dispose();
    goal.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final n = name.text.trim();
    if (n.isEmpty) {
      setState(() => error = 'Вкажи назву.');
      return;
    }
    final g = goal.text.trim().isEmpty ? null : parseAmount(goal.text);
    if (goal.text.trim().isNotEmpty && (g == null || g <= 0)) {
      setState(() => error = 'Ціль має бути числом більше нуля.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.state.saveCategory(
        id: widget.existing?.id,
        name: n,
        color: color,
        goalAmount: g,
        goalCurrency: goalCurrency,
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      setState(() => error = 'Не вдалося зберегти. Перевір інтернет.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Видалити категорію?'),
        content: const Text('Позиції з неї не зникнуть, а перейдуть у «Без категорії».'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Скасувати')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Видалити')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => busy = true);
    try {
      await widget.state.deleteCategory(widget.existing!.id);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      setState(() => error = 'Не вдалося видалити. Перевір інтернет.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Нова категорія' : 'Категорія'),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: name,
                autofocus: widget.existing == null,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Назва',
                  hintText: 'напр. На машину',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              const Text('Колір'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in palette)
                    InkWell(
                      onTap: () => setState(() => color = p),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: colorFromHex(p),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: color == p ? Theme.of(context).colorScheme.onSurface : Colors.transparent,
                            width: 2.5,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: goal,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Ціль (необов’язково)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      value: goalCurrency,
                      decoration: const InputDecoration(labelText: 'Валюта', border: OutlineInputBorder()),
                      items: [for (final c in currencies) DropdownMenuItem(value: c, child: Text(c))],
                      onChanged: (v) => setState(() => goalCurrency = v ?? 'UAH'),
                    ),
                  ),
                ],
              ),
              if (error != null) ...[
                const SizedBox(height: 10),
                Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        if (widget.existing != null)
          TextButton(onPressed: busy ? null : _delete, child: const Text('Видалити')),
        TextButton(onPressed: busy ? null : () => Navigator.pop(context), child: const Text('Скасувати')),
        FilledButton(onPressed: busy ? null : _save, child: const Text('Зберегти')),
      ],
    );
  }
}
