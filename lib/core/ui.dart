import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import 'money.dart';

String tr(BuildContext context, String ar, String en) =>
    Localizations.localeOf(context).languageCode == 'ar' ? ar : en;
String cash(BuildContext context, int amount) => money(
  amount,
  context.watch<SettingsProvider>().currency,
  Localizations.localeOf(context).languageCode,
);
String dayLabel(BuildContext context, DateTime date) =>
    DateFormat.yMMMd(Localizations.localeOf(context).languageCode).format(date);
const green = Color(0xFF047857);
const expenseRed = Color(0xFFDC2626);

class Category {
  final String id, ar, en;
  final IconData icon;
  final Color color;
  const Category(this.id, this.ar, this.en, this.icon, this.color);
  String label(BuildContext context) => tr(context, ar, en);
}

const incomeCategories = [
  Category(
    'salary',
    'الراتب',
    'Salary',
    Icons.payments_outlined,
    Color(0xFF047857),
  ),
  Category(
    'extra',
    'عمل إضافي',
    'Side work',
    Icons.work_outline,
    Color(0xFF2563EB),
  ),
  Category('gift', 'الهدايا', 'Gifts', Icons.card_giftcard, Color(0xFF9333EA)),
  Category(
    'bonus',
    'المكافآت',
    'Bonus',
    Icons.stars_outlined,
    Color(0xFFD97706),
  ),
  Category(
    'other_income',
    'مصادر أخرى',
    'Other income',
    Icons.more_horiz,
    Color(0xFF64748B),
  ),
];
const expenseCategories = [
  Category('food', 'طعام وشراب', 'Food', Icons.restaurant, Color(0xFFEA580C)),
  Category(
    'shopping',
    'التسوق',
    'Shopping',
    Icons.shopping_bag_outlined,
    Color(0xFF9333EA),
  ),
  Category(
    'transport',
    'المواصلات',
    'Transport',
    Icons.directions_bus_outlined,
    Color(0xFF2563EB),
  ),
  Category(
    'bills',
    'الفواتير',
    'Bills',
    Icons.receipt_long_outlined,
    Color(0xFF0891B2),
  ),
  Category(
    'health',
    'الصحة',
    'Health',
    Icons.medical_services_outlined,
    Color(0xFFDC2626),
  ),
  Category(
    'education',
    'التعليم',
    'Education',
    Icons.school_outlined,
    Color(0xFF4F46E5),
  ),
  Category(
    'housing',
    'السكن',
    'Housing',
    Icons.home_outlined,
    Color(0xFF047857),
  ),
  Category(
    'leisure',
    'الترفيه',
    'Leisure',
    Icons.sports_esports_outlined,
    Color(0xFFDB2777),
  ),
  Category(
    'other_expense',
    'مصاريف أخرى',
    'Other expenses',
    Icons.more_horiz,
    Color(0xFF64748B),
  ),
];
Category categoryOf(String id) => [
  ...incomeCategories,
  ...expenseCategories,
].firstWhere((c) => c.id == id, orElse: () => expenseCategories.last);
ThemeData appTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: green, brightness: brightness);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    brightness: brightness,
    scaffoldBackgroundColor: dark
        ? const Color(0xFF101915)
        : const Color(0xFFF5F7F6),
    appBarTheme: const AppBarThemeData(
      centerTitle: false,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      color: dark ? const Color(0xFF1B2821) : Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: scheme.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      indicatorColor: scheme.primaryContainer,
    ),
  );
}

void message(BuildContext context, String ar, String en) =>
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(tr(context, ar, en))));
