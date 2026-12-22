import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../core/money.dart';
import '../core/ui.dart';
import '../providers/settings_provider.dart';
import '../providers/ledger_provider.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _revision = 0;
  Future<void> _resetBudget() async {
    final ledger = context.read<LedgerProvider>();
    if (ledger.busy ||
        context.read<SettingsProvider>().busy ||
        ledger.budget == null) {
      return;
    }
    final month = ledger.month;
    final label = DateFormat.yMMMM(
      Localizations.localeOf(context).languageCode,
    ).format(month);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr(dialogContext, 'تصفير الميزانية؟', 'Reset budget?')),
        content: Text(
          tr(
            dialogContext,
            'سيتم تصفير ميزانية $label فقط. ستبقى العمليات وميزانيات الأشهر الأخرى محفوظة.',
            'Reset the budget for $label only? Transactions and other months’ budgets will be kept.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(tr(dialogContext, 'إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(tr(dialogContext, 'تصفير', 'Reset')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ledger.resetBudget(forMonth: month);
      if (mounted) message(context, 'تم تصفير الميزانية', 'Budget reset');
    } catch (_) {
      if (mounted) {
        message(
          context,
          'تعذر تصفير الميزانية. حاول مجدداً.',
          'Could not reset budget. Try again.',
        );
      }
    }
  }

  Future<void> _apply(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (_) {
      if (context.mounted) {
        message(context, 'تعذر حفظ الإعداد', 'Could not save setting');
      }
    } finally {
      if (mounted) setState(() => _revision++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>(),
        l = context.watch<LedgerProvider>();
    return PageBody(
      children: [
        Panel(
          child: Column(
            children: [
              Image.asset('assets/logo.png', width: 72, height: 72),
              const SizedBox(height: 10),
              Text(
                tr(context, 'مصروفي', 'Masroufi'),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(tr(context, 'الإصدار 1.0.3', 'Version 1.0.3')),
            ],
          ),
        ),
        SectionTitle(tr(context, 'التفضيلات', 'Preferences')),
        Panel(
          child: Column(
            children: [
              DropdownButtonFormField<String>(
                key: ValueKey('language:${s.language}:$_revision'),
                initialValue: s.language,
                decoration: InputDecoration(
                  labelText: tr(context, 'اللغة', 'Language'),
                ),
                items: const [
                  DropdownMenuItem(value: 'ar', child: Text('العربية')),
                  DropdownMenuItem(value: 'en', child: Text('English')),
                ],
                onChanged: s.busy
                    ? null
                    : (v) {
                        if (v != null) _apply(context, () => s.setLanguage(v));
                      },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<ThemeMode>(
                key: ValueKey('theme:${s.theme}:$_revision'),
                initialValue: s.theme,
                decoration: InputDecoration(
                  labelText: tr(context, 'المظهر', 'Theme'),
                ),
                items: [
                  DropdownMenuItem(
                    value: ThemeMode.system,
                    child: Text(tr(context, 'حسب النظام', 'System')),
                  ),
                  DropdownMenuItem(
                    value: ThemeMode.light,
                    child: Text(tr(context, 'فاتح', 'Light')),
                  ),
                  DropdownMenuItem(
                    value: ThemeMode.dark,
                    child: Text(tr(context, 'داكن', 'Dark')),
                  ),
                ],
                onChanged: s.busy
                    ? null
                    : (v) {
                        if (v != null) _apply(context, () => s.setTheme(v));
                      },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                key: ValueKey('currency:${s.currency}:$_revision'),
                initialValue: s.currency,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: tr(
                    context,
                    'عملة السجل المالي',
                    'Ledger currency',
                  ),
                ),
                items: [
                  for (final currency in ledgerCurrencies)
                    DropdownMenuItem(
                      value: currency,
                      child: Text(
                        currency == 'IQD'
                            ? tr(
                                context,
                                'دينار عراقي (IQD)',
                                'Iraqi dinar (IQD)',
                              )
                            : currency,
                      ),
                    ),
                ],
                onChanged: l.currencyLocked || l.busy || s.busy
                    ? null
                    : (v) {
                        if (v != null) _apply(context, () => s.setCurrency(v));
                      },
              ),
              const SizedBox(height: 8),
              Text(
                l.currencyLocked
                    ? tr(
                        context,
                        'العملة مقفلة لوجود بيانات مالية أو ميزانيات.',
                        'Currency is locked because financial records or budgets exist.',
                      )
                    : tr(
                        context,
                        'اختر عملتك قبل تسجيل أول عملية أو ميزانية.',
                        'Choose your currency before recording the first transaction or budget.',
                      ),
              ),
            ],
          ),
        ),
        SectionTitle(tr(context, 'الميزانية', 'Budget')),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const CircleAvatar(child: Icon(Icons.savings_outlined)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr(
                            context,
                            'ميزانية الشهر المحدد',
                            'Selected month’s budget',
                          ),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat.yMMMM(
                            Localizations.localeOf(context).languageCode,
                          ).format(l.month),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                cash(context, l.budget?.amountMinor ?? 0),
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: l.busy || s.busy || l.budget == null
                    ? null
                    : _resetBudget,
                icon: const Icon(Icons.restart_alt_rounded),
                label: Text(tr(context, 'تصفير الميزانية', 'Reset budget')),
              ),
            ],
          ),
        ),
        SectionTitle(tr(context, 'حول التطبيق', 'About')),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(
                  context,
                  'مصروفي يساعد الأسر على تنظيم الميزانية ومتابعة الدخل والنفقات.',
                  'Masroufi helps households organize budgets, income and expenses.',
                ),
              ),
              const SizedBox(height: 12),
              Text(
                tr(
                  context,
                  'مصدر أسعار الصرف: ExchangeRate-API (تحديث يومي عادةً).',
                  'Exchange rate source: ExchangeRate-API (usually updated daily).',
                ),
              ),
              const SizedBox(height: 12),
              Text(
                tr(context, 'الخصوصية', 'Privacy'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                tr(
                  context,
                  'البيانات المالية محفوظة على جهازك في SQLite دون تسجيل دخول أو إرسالها للخارج. قاعدة البيانات غير مشفرة على مستوى التطبيق. خدمة الإنترنت تجلب أسعار الصرف العامة فقط.',
                  'Financial records are stored locally in SQLite without login or remote transmission. The app does not encrypt its database. Internet access is only used to fetch public exchange rates.',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
