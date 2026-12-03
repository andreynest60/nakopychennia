import 'package:flutter/material.dart' hide Category, Summary;

import '../format.dart';
import '../models.dart';
import '../state.dart';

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
    final theme = Theme.of(context);
    final s = state.summary;
    if (state.categories.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 60),
          Text('Категорій ще немає', textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          const Text(
            'Категорії — це твої «конверти»: подушка безпеки, гроші на машину, на відпустку. '
            'Для кожної можна задати ціль.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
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
    return ListView(
      padding: const EdgeInsets.only(bottom: 96, top: 8),
      children: [
        for (final c in state.categories) ...[
          Builder(builder: (context) {
            final slice = s.byCategory.where((x) => x.key == c.id);
            final uah = slice.isEmpty ? 0.0 : slice.first.uah;
            final count = state.positions.where((p) => p.categoryId == c.id).length;
            double? goalUah;
            if (c.goalAmount != null) {
              goalUah = c.goalCurrency == 'UAH' ? c.goalAmount : state.rates?.toUah(c.goalAmount!, c.goalCurrency);
            }
            final progress = goalUah == null || goalUah <= 0 ? null : (uah / goalUah).clamp(0.0, 1.0);
            return ListTile(
              leading: CircleAvatar(backgroundColor: colorFromHex(c.color), radius: 10),
              title: Text(c.name),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$count поз. · ${fmtUah(uah)}'),
                  if (progress != null) ...[
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        color: colorFromHex(c.color),
                        backgroundColor: theme.colorScheme.surfaceContainerHighest,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text('Ціль ${fmtMoney(c.goalAmount, c.goalCurrency)} · ${fmtPct(progress * 100)}'),
                  ],
                ],
              ),
              trailing: const Icon(Icons.edit_outlined),
              onTap: () => openCategoryForm(context, state, existing: c),
            );
          }),
          const Divider(height: 1, indent: 16, endIndent: 16),
        ],
      ],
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
