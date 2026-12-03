import 'package:flutter/material.dart' hide Category, Summary;

import '../calc.dart';
import '../format.dart';
import '../models.dart';
import '../state.dart';

Future<void> openPositionForm(BuildContext context, AppState state, {Position? existing}) {
  return Navigator.of(context).push(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => PositionForm(state: state, existing: existing),
    ),
  );
}

class PositionForm extends StatefulWidget {
  final AppState state;
  final Position? existing;
  const PositionForm({super.key, required this.state, this.existing});

  @override
  State<PositionForm> createState() => _PositionFormState();
}

class _PositionFormState extends State<PositionForm> {
  final _form = GlobalKey<FormState>();
  late String kind;
  late String currency;
  String? categoryId;
  late final TextEditingController name;
  late final TextEditingController place;
  late final TextEditingController amount;
  late final TextEditingController rate;
  late final TextEditingController note;
  DateTime? start;
  DateTime? end;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    kind = p?.kind ?? 'card';
    currency = p?.currency ?? 'UAH';
    categoryId = widget.state.categoryById(p?.categoryId)?.id;
    name = TextEditingController(text: p?.name ?? '');
    place = TextEditingController(text: p?.place ?? '');
    amount = TextEditingController(text: p == null ? '' : plainNum(p.amount));
    rate = TextEditingController(text: plainNum(p?.rate));
    note = TextEditingController(text: p?.note ?? '');
    start = p?.start;
    end = p?.end;
  }

  @override
  void dispose() {
    for (final c in [name, place, amount, rate, note]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get withYield => kind == 'deposit' || kind == 'ovdp';

  Future<void> _pickDate(bool isStart) async {
    final now = today();
    final initial = (isStart ? start : end) ?? (isStart ? now : now.add(const Duration(days: 180)));
    final d = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: isStart ? 'Дата відкриття / купівлі' : 'Дата погашення',
    );
    if (d == null) return;
    setState(() {
      if (isStart) {
        start = d;
      } else {
        end = d;
      }
    });
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (withYield && start != null && end != null && !end!.isAfter(start!)) {
      _snack('Дата погашення має бути пізніше за дату відкриття.');
      return;
    }
    setState(() => busy = true);
    try {
      await widget.state.savePosition(
        id: widget.existing?.id,
        kind: kind,
        name: name.text.trim(),
        place: place.text.trim(),
        categoryId: categoryId,
        currency: currency,
        amount: parseAmount(amount.text)!,
        rate: parseAmount(rate.text),
        start: start,
        end: end,
        note: note.text.trim(),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      _snack('Не вдалося зберегти. Перевір інтернет і спробуй ще раз.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Видалити позицію?'),
        content: Text('«${widget.existing!.name}» зникне з усіх пристроїв. Скасувати це не можна.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Скасувати')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Видалити')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => busy = true);
    try {
      await widget.state.deletePosition(widget.existing!.id);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      _snack('Не вдалося видалити. Перевір інтернет.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _snack(String t) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  @override
  Widget build(BuildContext context) {
    final cats = widget.state.categories;
    final preview = parseAmount(amount.text);
    final uah = preview == null ? null : widget.state.rates?.toUah(preview, currency);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'Нова позиція' : 'Редагування'),
        actions: [
          if (widget.existing != null)
            IconButton(tooltip: 'Видалити', onPressed: busy ? null : _delete, icon: const Icon(Icons.delete_outline)),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton(onPressed: busy ? null : _save, child: const Text('Зберегти')),
          ),
        ],
      ),
      body: Form(
        key: _form,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final k in kinds)
                      ChoiceChip(
                        label: Text(kindLabels[k]!),
                        selected: kind == k,
                        onSelected: (_) => setState(() => kind = k),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: name,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Назва',
                    hintText: 'напр. Депозит на 6 місяців',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Вкажи назву' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: place,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Де (банк, брокер, вдома)',
                    hintText: 'напр. Монобанк',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  value: categoryId,
                  decoration: const InputDecoration(labelText: 'Категорія', border: OutlineInputBorder()),
                  items: [
                    const DropdownMenuItem<String?>(value: null, child: Text('Без категорії')),
                    for (final c in cats)
                      DropdownMenuItem<String?>(
                        value: c.id,
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(color: colorFromHex(c.color), shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 8),
                            Text(c.name),
                          ],
                        ),
                      ),
                  ],
                  onChanged: (v) => setState(() => categoryId = v),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: amount,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: kind == 'ovdp' ? 'Сума за номіналом' : 'Сума',
                          border: const OutlineInputBorder(),
                          helperText: currency == 'UAH' || uah == null ? null : '≈ ${fmtUah(uah)}',
                        ),
                        onChanged: (_) => setState(() {}),
                        validator: (v) {
                          final a = parseAmount(v ?? '');
                          if (a == null) return 'Вкажи суму';
                          if (a < 0) return 'Сума не може бути від’ємною';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        value: currency,
                        decoration: const InputDecoration(labelText: 'Валюта', border: OutlineInputBorder()),
                        items: [
                          for (final c in currencies) DropdownMenuItem(value: c, child: Text(c)),
                        ],
                        onChanged: (v) => setState(() => currency = v ?? 'UAH'),
                      ),
                    ),
                  ],
                ),
                if (withYield) ...[
                  const SizedBox(height: 20),
                  Text(
                    kind == 'deposit' ? 'Умови депозиту' : 'Умови облігацій',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: rate,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: kind == 'ovdp' ? 'Дохідність, % річних' : 'Ставка, % річних',
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      final r = parseAmount(v);
                      if (r == null || r < 0 || r > 100) return 'Від 0 до 100';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickDate(true),
                          icon: const Icon(Icons.event),
                          label: Text(start == null ? 'Дата відкриття' : 'Від ${fmtDate(start)}'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickDate(false),
                          icon: const Icon(Icons.event_available),
                          label: Text(end == null ? 'Дата погашення' : 'До ${fmtDate(end)}'),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: note,
                  decoration: const InputDecoration(
                    labelText: 'Нотатка',
                    hintText: 'напр. ISIN, номінал, автопролонгація',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
