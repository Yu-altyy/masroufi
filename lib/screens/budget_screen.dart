import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/ui.dart';
import '../core/money.dart';
import '../providers/ledger_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/common.dart';

class BudgetCard extends StatelessWidget {
  final bool link;
  const BudgetCard({super.key, this.link = true});
  @override
  Widget build(BuildContext context) {
    final l = context.watch<LedgerProvider>(), b = l.budget;
    final usage = b?.usage(l.expenses) ?? 0.0;
    final color = usage >= 1
        ? expenseRed
        : usage >= .8
        ? const Color(0xFFD97706)
        : Theme.of(context).colorScheme.primary;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.savings_outlined),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr(context, 'ميزانية الشهر', 'Monthly budget'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (link)
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const BudgetScreen(),
                    ),
                  ),
                  child: Text(
                    b == null
                        ? tr(context, 'تحديد', 'Set')
                        : tr(context, 'تعديل', 'Edit'),
                  ),
                ),
            ],
          ),
          if (b == null)
            Text(
              tr(
                context,
                'حدد ميزانية لتتابع إنفاقك هذا الشهر.',
                'Set a budget to track your monthly spending.',
              ),
            )
          else ...[
            const SizedBox(height: 12),
            Text(
              cash(context, b.remaining(l.expenses)),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(tr(context, 'المتبقي من الميزانية', 'Budget remaining')),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                minHeight: 9,
                value: usage.clamp(0.0, 1.0).toDouble(),
                color: color,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                Text('${(usage * 100).toStringAsFixed(0)}%'),
                Text(
                  '${cash(context, l.expenses)} / ${cash(context, b.amountMinor)}',
                ),
              ],
            ),
            if (usage >= .8)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  usage > 1
                      ? tr(context, 'لقد تجاوزت الميزانية', 'Budget exceeded')
                      : usage == 1
                      ? tr(context, 'بلغت حد الميزانية', 'Budget limit reached')
                      : tr(
                          context,
                          'اقتربت من حد الميزانية',
                          'Approaching budget limit',
                        ),
                  style: TextStyle(color: color, fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ledger = context.watch<LedgerProvider>();
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'الميزانية', 'Budget'))),
      body: PageBody(
        children: [
          const MonthSelector(),
          const BudgetCard(link: false),
          _BudgetEditor(
            key: ValueKey(ledger.month),
            budget: ledger.budget?.amountMinor,
          ),
        ],
      ),
    );
  }
}

// A separate editor for each month prevents carrying unsaved amounts into another month.
class _BudgetEditor extends StatefulWidget {
  final int? budget;
  const _BudgetEditor({super.key, required this.budget});

  @override
  State<_BudgetEditor> createState() => _BudgetEditorState();
}

class _BudgetEditorState extends State<_BudgetEditor> {
  final _form = GlobalKey<FormState>();
  late final _amount = TextEditingController(
    text: widget.budget == null
        ? ''
        : minorInput(
            widget.budget!,
            currency: context.read<SettingsProvider>().currency,
          ),
  );
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (_saving ||
        context.read<SettingsProvider>().busy ||
        !_form.currentState!.validate()) {
      return;
    }
    setState(() => _saving = true);
    try {
      await context.read<LedgerProvider>().saveBudget(
        parseMinor(
          _amount.text,
          currency: context.read<SettingsProvider>().currency,
        )!,
      );
      if (mounted) message(context, 'تم حفظ الميزانية', 'Budget saved');
    } catch (_) {
      if (mounted) {
        message(context, 'تعذر حفظ الميزانية', 'Could not save budget');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    return Form(
      key: _form,
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr(
                context,
                'حدد ميزانيتك للشهر المحدد',
                'Set your budget for the selected month',
              ),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _amount,
              enabled: !_saving,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: tr(context, 'الميزانية', 'Budget'),
                suffixText: settings.currency,
              ),
              validator: (s) =>
                  parseMinor(s ?? '', currency: settings.currency) == null
                  ? tr(
                      context,
                      'أدخل مبلغاً صحيحاً وموجباً',
                      'Enter a valid positive amount',
                    )
                  : null,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _saving || settings.busy ? null : save,
              child: Text(tr(context, 'حفظ الميزانية', 'Save budget')),
            ),
          ],
        ),
      ),
    );
  }
}
