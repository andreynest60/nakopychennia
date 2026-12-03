import 'dart:convert';

import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Snapshot;

import 'calc.dart';
import 'models.dart';
import 'rates.dart';

/// Усі дані користувача: категорії, позиції, курси, історія.
/// Остання завантажена копія зберігається на пристрої, щоб її було видно без інтернету.
class AppState extends ChangeNotifier {
  final SupabaseClient db = Supabase.instance.client;

  List<Category> categories = [];
  List<Position> positions = [];
  List<Snapshot> snapshots = [];
  Rates? rates;

  bool loading = false;
  bool fromCache = false;
  String? error;

  String get userId => db.auth.currentUser!.id;
  String get _cacheKey => 'cache_v1_$userId';

  Summary get summary => summarize(positions, categories, rates);

  Category? categoryById(String? id) {
    if (id == null) return null;
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  Future<void> init() async {
    await _loadCache();
    await refresh();
  }

  Future<void> refresh() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        db.from('categories').select().order('sort').order('created_at'),
        db.from('positions').select().order('created_at'),
        db.from('snapshots').select('day,total_uah').order('day').limit(1000),
      ]);
      categories = (results[0] as List).map((e) => Category.fromJson(Map<String, dynamic>.from(e))).toList();
      positions = (results[1] as List).map((e) => Position.fromJson(Map<String, dynamic>.from(e))).toList();
      snapshots = (results[2] as List).map((e) => Snapshot.fromJson(Map<String, dynamic>.from(e))).toList();
      fromCache = false;
    } catch (e) {
      error = 'Немає зв’язку з базою. Показано останні збережені дані.';
      fromCache = true;
    }
    try {
      rates = await fetchNbuRates();
    } catch (_) {
      // Залишаємо курси з кешу.
    }
    loading = false;
    notifyListeners();
    await _saveCache();
    if (!fromCache) await _saveSnapshot();
  }

  Future<void> _saveSnapshot() async {
    if (rates == null || positions.isEmpty) return;
    final s = summary;
    if (s.missingRates) return;
    final day = dateStr(today())!;
    try {
      await db.from('snapshots').upsert(
        {'user_id': userId, 'day': day, 'total_uah': s.totalUah.roundToDouble()},
        onConflict: 'user_id,day',
      );
      snapshots.removeWhere((x) => dateStr(x.day) == day);
      snapshots.add(Snapshot(today(), s.totalUah.roundToDouble()));
      snapshots.sort((a, b) => a.day.compareTo(b.day));
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _loadCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null) return;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      categories = (j['categories'] as List).map((e) => Category.fromJson(Map<String, dynamic>.from(e))).toList();
      positions = (j['positions'] as List).map((e) => Position.fromJson(Map<String, dynamic>.from(e))).toList();
      snapshots = (j['snapshots'] as List).map((e) => Snapshot.fromJson(Map<String, dynamic>.from(e))).toList();
      rates = Rates.fromJson(j['rates'] == null ? null : Map<String, dynamic>.from(j['rates']));
      fromCache = true;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _saveCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _cacheKey,
        jsonEncode({
          'categories': categories.map((c) => c.toJson()).toList(),
          'positions': positions.map((p) => p.toJson()).toList(),
          'snapshots': snapshots.map((s) => s.toJson()).toList(),
          'rates': rates?.toJson(),
        }),
      );
    } catch (_) {}
  }

  // ---------- Категорії ----------

  Future<void> saveCategory({
    String? id,
    required String name,
    required String color,
    double? goalAmount,
    required String goalCurrency,
  }) async {
    final row = {
      'name': name,
      'color': color,
      'goal_amount': goalAmount,
      'goal_currency': goalCurrency,
    };
    if (id == null) {
      final sort = categories.isEmpty ? 0 : categories.map((c) => c.sort).reduce((a, b) => a > b ? a : b) + 1;
      await db.from('categories').insert({...row, 'user_id': userId, 'sort': sort});
    } else {
      await db.from('categories').update(row).eq('id', id);
    }
    await refresh();
  }

  Future<void> deleteCategory(String id) async {
    await db.from('categories').delete().eq('id', id);
    await refresh();
  }

  Future<void> addDefaultCategories() async {
    final names = ['Подушка безпеки', 'Вільні гроші', 'На ціль'];
    final rows = <Map<String, dynamic>>[];
    for (var i = 0; i < names.length; i++) {
      rows.add({'user_id': userId, 'name': names[i], 'color': palette[i], 'goal_currency': 'UAH', 'sort': i});
    }
    await db.from('categories').insert(rows);
    await refresh();
  }

  // ---------- Позиції ----------

  Future<void> savePosition({
    String? id,
    required String kind,
    required String name,
    String? place,
    String? categoryId,
    required String currency,
    required double amount,
    double? rate,
    DateTime? start,
    DateTime? end,
    String? note,
  }) async {
    final withYield = kind == 'deposit' || kind == 'ovdp';
    final row = {
      'kind': kind,
      'name': name,
      'place': (place == null || place.isEmpty) ? null : place,
      'category_id': categoryId,
      'currency': currency,
      'amount': amount,
      'rate': withYield ? rate : null,
      'start_date': withYield ? dateStr(start) : null,
      'end_date': withYield ? dateStr(end) : null,
      'note': (note == null || note.isEmpty) ? null : note,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    if (id == null) {
      await db.from('positions').insert({...row, 'user_id': userId});
    } else {
      await db.from('positions').update(row).eq('id', id);
    }
    await refresh();
  }

  Future<void> deletePosition(String id) async {
    await db.from('positions').delete().eq('id', id);
    await refresh();
  }

  Future<void> signOut() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_cacheKey);
    } catch (_) {}
    await db.auth.signOut();
  }
}
