import 'package:flutter/material.dart' hide Category, Summary;
import 'package:google_fonts/google_fonts.dart';

/// Кольори й типографіка застосунку — у стилі дашборда «Мої накопичення».
class Palette {
  static const green = Color(0xFF1F6B57);
  static const orange = Color(0xFFD9822B);
  static const good = Color(0xFF2E8B57);
  static const bad = Color(0xFFC0392B);

  // Світла тема: теплий «паперовий» фон.
  static const lightBg = Color(0xFFF6F4EF);
  static const lightPanel = Color(0xFFFFFFFF);
  static const lightBorder = Color(0xFFE5E0D6);
  static const lightFg = Color(0xFF1D1C1A);
  static const lightMuted = Color(0xFF6E6A62);

  // Темна тема.
  static const darkBg = Color(0xFF0D0D0D);
  static const darkPanel = Color(0xFF1C1C1C);
  static const darkBorder = Color(0xFF333333);
  static const darkFg = Color(0xFFF2F2F2);
  static const darkMuted = Color(0xFF9A9A9A);
}

extension AppColors on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get bg => isDark ? Palette.darkBg : Palette.lightBg;
  Color get panel => isDark ? Palette.darkPanel : Palette.lightPanel;
  Color get border => isDark ? Palette.darkBorder : Palette.lightBorder;
  Color get fg => isDark ? Palette.darkFg : Palette.lightFg;
  Color get muted => isDark ? Palette.darkMuted : Palette.lightMuted;
  Color get track => isDark ? const Color(0xFF262626) : const Color(0xFFEDE9E1);
}

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: Palette.green, brightness: b).copyWith(
    primary: dark ? const Color(0xFF6CC3A6) : Palette.green,
    surface: dark ? Palette.darkBg : Palette.lightBg,
    onSurface: dark ? Palette.darkFg : Palette.lightFg,
    onSurfaceVariant: dark ? Palette.darkMuted : Palette.lightMuted,
    outlineVariant: dark ? Palette.darkBorder : Palette.lightBorder,
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true, brightness: b);
  final text = GoogleFonts.interTextTheme(base.textTheme).apply(
    bodyColor: scheme.onSurface,
    displayColor: scheme.onSurface,
  );
  return base.copyWith(
    scaffoldBackgroundColor: scheme.surface,
    textTheme: text,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: serif(22, color: scheme.onSurface),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? Palette.darkPanel : Palette.lightPanel,
      surfaceTintColor: Colors.transparent,
      indicatorColor: scheme.primary.withAlpha(40),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: scheme.surface,
      indicatorColor: scheme.primary.withAlpha(40),
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1, thickness: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? Palette.darkPanel : Palette.lightPanel,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
    ),
  );
}

/// Шрифт із засічками для великих чисел і заголовків.
TextStyle serif(double size, {Color? color, FontWeight weight = FontWeight.w400}) =>
    GoogleFonts.sourceSerif4(fontSize: size, color: color, fontWeight: weight, height: 1.15,
        fontFeatures: const [FontFeature.tabularFigures()]);

const tabular = [FontFeature.tabularFigures()];

/// Картка з тонкою рамкою, як на дашборді.
class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final VoidCallback? onTap;
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.color, this.onTap});

  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? context.panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.border),
      ),
      child: child,
    );
    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(borderRadius: BorderRadius.circular(14), onTap: onTap, child: box),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  const SectionTitle(this.title, {super.key, this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: context.fg)),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(subtitle!, style: TextStyle(fontSize: 12.5, color: context.muted)),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class Dot extends StatelessWidget {
  final Color color;
  final double size;
  const Dot(this.color, {super.key, this.size = 10});

  @override
  Widget build(BuildContext context) =>
      Container(width: size, height: size, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
}

/// Рядок «назва — смужка — сума · частка».
class BarRow extends StatelessWidget {
  final String label;
  final Color color;
  final double fraction;
  final String value;
  final String? sub;
  final Widget? leading;
  const BarRow({
    super.key,
    required this.label,
    required this.color,
    required this.fraction,
    required this.value,
    this.sub,
    this.leading,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 8)],
              Expanded(
                child: Text(label, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, color: context.fg)),
              ),
              Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: context.fg, fontFeatures: tabular)),
              if (sub != null) ...[
                const SizedBox(width: 8),
                Text(sub!, style: TextStyle(fontSize: 12.5, color: context.muted, fontFeatures: tabular)),
              ],
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Stack(
              children: [
                Container(height: 8, color: context.track),
                FractionallySizedBox(
                  widthFactor: fraction.clamp(0.0, 1.0),
                  child: Container(height: 8, color: color),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Плитка з іконкою для типу позиції.
class KindIcon extends StatelessWidget {
  final String kind;
  final Color color;
  const KindIcon(this.kind, {super.key, required this.color});

  IconData get icon {
    switch (kind) {
      case 'card':
        return Icons.credit_card_rounded;
      case 'cash':
        return Icons.payments_rounded;
      case 'deposit':
        return Icons.account_balance_rounded;
      case 'ovdp':
        return Icons.receipt_long_rounded;
      default:
        return Icons.savings_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: color.withAlpha(context.isDark ? 60 : 30), borderRadius: BorderRadius.circular(10)),
      child: Icon(icon, size: 21, color: color),
    );
  }
}

/// Кольори типів — однакові на всіх екранах.
const kindColors = {
  'card': Color(0xFF4A86E8),
  'cash': Color(0xFFD9703A),
  'deposit': Color(0xFF4BA58A),
  'ovdp': Color(0xFFC9963A),
  'other': Color(0xFFD0588F),
};

Color kindColor(String k) => kindColors[k] ?? const Color(0xFF5C6B7A);

/// Центрує вміст і обмежує ширину на великих екранах (Mac).
class PageBody extends StatelessWidget {
  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  final EdgeInsets padding;
  const PageBody({super.key, required this.children, this.onRefresh, this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 100)});

  @override
  Widget build(BuildContext context) {
    final list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: padding,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ),
      ],
    );
    if (onRefresh == null) return list;
    return RefreshIndicator(onRefresh: onRefresh!, child: list);
  }
}

/// Кольори рядів, як на дашборді: перший — синій, далі помаранчевий, зелений…
const seriesColors = [
  Color(0xFF4A86E8),
  Color(0xFFD9703A),
  Color(0xFF4BA58A),
  Color(0xFFC9963A),
  Color(0xFFD0588F),
  Color(0xFF8E6BD6),
];
