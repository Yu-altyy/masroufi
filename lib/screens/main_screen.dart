import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../providers/currency_provider.dart';
import '../core/ui.dart';
import 'dashboard_screen.dart';
import 'transactions_screen.dart';
import 'statistics_screen.dart';
import 'currency_screen.dart';
import 'settings_screen.dart';
import 'transaction_form.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _index = 0;
  late final List<Widget?> _pages = [
    DashboardScreen(onAll: () => _select(1)),
    null,
    null,
    null,
    null,
  ];

  void _select(int index) {
    if (context.read<SettingsProvider>().busy) return;
    final revisit = index == 3 && _pages[3] != null;
    setState(() {
      _index = index;
      _pages[index] ??= switch (index) {
        1 => const TransactionsScreen(),
        2 => const StatisticsScreen(),
        3 => const CurrencyScreen(),
        4 => const SettingsScreen(),
        _ => DashboardScreen(onAll: () => _select(1)),
      };
    });
    if (revisit) context.read<CurrencyProvider>().load();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final currency = context.select<SettingsProvider, String>(
      (settings) => settings.currency,
    );
    final titles = [
      tr(context, 'مصروفي', 'Masroufi'),
      tr(context, 'العمليات', 'Transactions'),
      tr(context, 'الإحصائيات', 'Statistics'),
      tr(context, 'العملات', 'Currencies'),
      tr(context, 'الإعدادات', 'Settings'),
    ];
    final labels = [
      tr(context, 'الرئيسية', 'Home'),
      tr(context, 'العمليات', 'Activity'),
      tr(context, 'الإحصائيات', 'Stats'),
      tr(context, 'العملات', 'Currency'),
      tr(context, 'الإعدادات', 'Settings'),
    ];
    const icons = [
      Icons.home_outlined,
      Icons.receipt_long_outlined,
      Icons.bar_chart_rounded,
      Icons.currency_exchange_rounded,
      Icons.settings_outlined,
    ];
    const selectedIcons = [
      Icons.home_rounded,
      Icons.receipt_long_rounded,
      Icons.bar_chart_rounded,
      Icons.currency_exchange_rounded,
      Icons.settings_rounded,
    ];
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(112),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                    colors: dark
                        ? const [Color(0xFF104B3A), Color(0xFF062D24)]
                        : const [Color(0xFF078663), Color(0xFF034C3C)],
                  ),
                ),
                child: Stack(
                  children: [
                    PositionedDirectional(
                      end: -28,
                      top: -50,
                      child: Container(
                        width: 160,
                        height: 160,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: .07),
                            width: 24,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 18,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .14),
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: .2),
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(11),
                              child: Image.asset(
                                'assets/logo.png',
                                excludeFromSemantics: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tr(
                                    context,
                                    'أموالك، بوضوح',
                                    'Money, made clear',
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: .75),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 180),
                                  child: Text(
                                    titles[_index],
                                    key: ValueKey(_index),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Tooltip(
                            message: tr(
                              context,
                              'عملة السجل المالي',
                              'Ledger currency',
                            ),
                            child: Material(
                              color: Colors.white.withValues(alpha: .13),
                              borderRadius: BorderRadius.circular(14),
                              child: InkWell(
                                onTap: () => _select(4),
                                borderRadius: BorderRadius.circular(14),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 12,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.account_balance_wallet_outlined,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        currency,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      body: IndexedStack(
        index: _index,
        children: [for (final page in _pages) page ?? const SizedBox.shrink()],
      ),
      floatingActionButton: _index < 2
          ? FloatingActionButton(
              backgroundColor: scheme.primary,
              foregroundColor: scheme.onPrimary,
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              onPressed: () => openTransaction(context),
              tooltip: tr(context, 'عملية جديدة', 'New transaction'),
              child: const Icon(Icons.add_rounded, size: 28),
            )
          : null,
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF1B2821) : Colors.white,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: .4),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: dark ? .18 : .05),
                  blurRadius: 24,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: Row(
                children: [
                  for (var index = 0; index < labels.length; index++)
                    Expanded(
                      child: Semantics(
                        selected: _index == index,
                        button: true,
                        label: labels[index],
                        excludeSemantics: true,
                        child: InkWell(
                          onTap: () => _select(index),
                          borderRadius: BorderRadius.circular(20),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOutCubic,
                                  width: 46,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: _index == index
                                        ? scheme.primary
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(14),
                                    boxShadow: _index == index
                                        ? [
                                            BoxShadow(
                                              color: scheme.primary.withValues(
                                                alpha: .2,
                                              ),
                                              blurRadius: 10,
                                              offset: const Offset(0, 3),
                                            ),
                                          ]
                                        : [],
                                  ),
                                  child: Icon(
                                    _index == index
                                        ? selectedIcons[index]
                                        : icons[index],
                                    size: 22,
                                    color: _index == index
                                        ? scheme.onPrimary
                                        : scheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  labels[index],
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 10,
                                    height: 1.2,
                                    fontWeight: _index == index
                                        ? FontWeight.w800
                                        : FontWeight.w500,
                                    color: _index == index
                                        ? scheme.primary
                                        : scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
