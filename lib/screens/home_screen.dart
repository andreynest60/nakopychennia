import 'package:flutter/material.dart' hide Category, Summary;

import '../state.dart';
import '../ui.dart';
import 'categories_screen.dart';
import 'overview_screen.dart';
import 'position_form.dart';
import 'positions_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final state = AppState();
  int tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    state.init();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    state.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    // Коли повертаєшся в застосунок, підтягуємо зміни з інших пристроїв.
    if (s == AppLifecycleState.resumed && !state.loading) state.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final pages = [
          OverviewScreen(state: state),
          PositionsScreen(state: state),
          CategoriesScreen(state: state),
        ];
        final wide = MediaQuery.of(context).size.width >= 760;
        final body = Column(
          children: [
            if (state.loading) const LinearProgressIndicator(minHeight: 2),
            Expanded(child: IndexedStack(index: tab, children: pages)),
          ],
        );
        final fab = tab == 0
            ? null
            : FloatingActionButton.extended(
                onPressed: () {
                  if (tab == 1) {
                    openPositionForm(context, state);
                  } else {
                    openCategoryForm(context, state);
                  }
                },
                icon: const Icon(Icons.add),
                label: Text(tab == 1 ? 'Позиція' : 'Категорія'),
              );
        final appBar = AppBar(
          toolbarHeight: 52,
          title: Row(
            children: [
              Icon(Icons.savings_rounded, size: 20, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Text('Накопичення', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.muted)),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Оновити',
              onPressed: state.loading ? null : state.refresh,
              icon: const Icon(Icons.refresh),
            ),
            PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'out') {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('Вийти з акаунта?'),
                      content: const Text('Дані залишаться в хмарі. Щоб їх побачити, увійди знову.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Скасувати')),
                        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Вийти')),
                      ],
                    ),
                  );
                  if (ok == true) await state.signOut();
                }
              },
              itemBuilder: (c) => [
                PopupMenuItem(
                  enabled: false,
                  child: Text(state.db.auth.currentUser?.email ?? ''),
                ),
                const PopupMenuItem(value: 'out', child: Text('Вийти')),
              ],
            ),
          ],
        );
        const destinations = [
          (Icons.pie_chart_outline, Icons.pie_chart, 'Огляд'),
          (Icons.account_balance_wallet_outlined, Icons.account_balance_wallet, 'Позиції'),
          (Icons.label_outline, Icons.label, 'Категорії'),
        ];
        if (wide) {
          return Scaffold(
            appBar: appBar,
            floatingActionButton: fab,
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: tab,
                  onDestinationSelected: (i) => setState(() => tab = i),
                  labelType: NavigationRailLabelType.all,
                  destinations: [
                    for (final d in destinations)
                      NavigationRailDestination(icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: Text(d.$3)),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ],
            ),
          );
        }
        return Scaffold(
          appBar: appBar,
          floatingActionButton: fab,
          body: body,
          bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            destinations: [
              for (final d in destinations)
                NavigationDestination(icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: d.$3),
            ],
          ),
        );
      },
    );
  }
}
