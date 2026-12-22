import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/money.dart';
import '../core/ui.dart';
import '../models/financial_transaction.dart';
import '../providers/ledger_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/common.dart';

Future<void> openTransaction(
  BuildContext context, {
  FinancialTransaction? transaction,
  String type = 'expense',
}) => Navigator.of(context).push<void>(
  MaterialPageRoute(
    builder: (_) =>
        TransactionForm(transaction: transaction, initialType: type),
  ),
);

class TransactionForm extends StatefulWidget {
  final FinancialTransaction? transaction;
  final String initialType;
  const TransactionForm({
    super.key,
    this.transaction,
    this.initialType = 'expense',
  });
  @override
  State<TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends State<TransactionForm> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title, _amount, _notes;
  late String _type;
  String? _category;
  late DateTime _date;
  bool _saving = false;
  @override
  void initState() {
    super.initState();
    final t = widget.transaction;
    _type = t?.type ?? widget.initialType;
    _category = t?.category;
    final now = DateTime.now();
    final month = context.read<LedgerProvider>().month;
    _date =
        t?.date ??
        (month.year == now.year && month.month == now.month
            ? now
            : DateTime(month.year, month.month));
    _title = TextEditingController(text: t?.title ?? '');
    _amount = TextEditingController(
      text: t == null
          ? ''
          : minorInput(
              t.amountMinor,
              currency: context.read<SettingsProvider>().currency,
            ),
    );
    _notes = TextEditingController(text: t?.notes ?? '');
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving ||
        context.read<SettingsProvider>().busy ||
        !_form.currentState!.validate()) {
      return;
    }
    setState(() => _saving = true);
    try {
      final old = widget.transaction;
      final transaction = FinancialTransaction.create(
        id: old?.id,
        title: _title.text.trim(),
        amountMinor: parseMinor(
          _amount.text,
          currency: context.read<SettingsProvider>().currency,
        )!,
        type: _type,
        category: _category!,
        date: _date,
        createdAt: old?.createdAt ?? DateTime.now(),
        notes: _notes.text.trim(),
      );
      await context.read<LedgerProvider>().save(transaction);
      if (!mounted) return;
      setState(() => _saving = false);
      Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        message(
          context,
          'تعذر الحفظ. حاول مجدداً.',
          'Could not save. Try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = _type == 'income' ? incomeCategories : expenseCategories;
    final currency = context.watch<SettingsProvider>().currency;
    final digits = currencyDigits(currency);
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.transaction == null
                ? tr(context, 'عملية جديدة', 'New transaction')
                : tr(context, 'تعديل العملية', 'Edit transaction'),
          ),
        ),
        body: Form(
          key: _form,
          child: PageBody(
            children: [
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(
                    value: 'income',
                    label: Text(tr(context, 'دخل', 'Income')),
                    icon: const Icon(Icons.south_west),
                  ),
                  ButtonSegment(
                    value: 'expense',
                    label: Text(tr(context, 'مصروف', 'Expense')),
                    icon: const Icon(Icons.north_east),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: _saving
                    ? null
                    : (s) => setState(() {
                        _type = s.first;
                        _category = null;
                      }),
              ),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(context, 'المبلغ', 'Amount'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const Key('amount'),
                      controller: _amount,
                      enabled: !_saving,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: Theme.of(context).textTheme.headlineSmall,
                      decoration: InputDecoration(
                        hintText: currency == 'IQD' ? '0.000' : '0.00',
                        suffixText: currency,
                      ),
                      validator: (v) =>
                          parseMinor(v ?? '', currency: currency) == null
                          ? tr(
                              context,
                              'أدخل مبلغاً موجباً بـ $digits منازل عشرية كحد أقصى',
                              'Enter a positive amount, up to $digits decimals',
                            )
                          : null,
                    ),
                  ],
                ),
              ),
              TextFormField(
                key: const Key('title'),
                controller: _title,
                enabled: !_saving,
                maxLength: 100,
                decoration: InputDecoration(
                  labelText: tr(context, 'عنوان العملية', 'Title'),
                  prefixIcon: const Icon(Icons.edit_outlined),
                ),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? tr(context, 'العنوان مطلوب', 'Title is required')
                    : null,
              ),
              DropdownButtonFormField<String>(
                key: ValueKey(_type),
                initialValue: _category,
                decoration: InputDecoration(
                  labelText: tr(context, 'التصنيف', 'Category'),
                  prefixIcon: const Icon(Icons.category_outlined),
                ),
                isExpanded: true,
                items: categories
                    .map(
                      (c) => DropdownMenuItem(
                        value: c.id,
                        child: Text(c.label(context)),
                      ),
                    )
                    .toList(),
                onChanged: _saving
                    ? null
                    : (v) => setState(() => _category = v),
                validator: (v) => v == null
                    ? tr(context, 'اختر تصنيفاً', 'Choose a category')
                    : null,
              ),
              Panel(
                padding: EdgeInsets.zero,
                child: ListTile(
                  enabled: !_saving,
                  leading: const Icon(Icons.calendar_today_outlined),
                  title: Text(tr(context, 'التاريخ', 'Date')),
                  subtitle: Text(dayLabel(context, _date)),
                  trailing: const Icon(Icons.edit_calendar),
                  onTap: () async {
                    final selected = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100, 12, 31),
                    );
                    if (selected != null && mounted) {
                      setState(() => _date = selected);
                    }
                  },
                ),
              ),
              TextFormField(
                controller: _notes,
                enabled: !_saving,
                maxLines: 3,
                maxLength: 300,
                decoration: InputDecoration(
                  labelText: tr(
                    context,
                    'ملاحظات (اختياري)',
                    'Notes (optional)',
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check),
                label: Text(tr(context, 'حفظ العملية', 'Save transaction')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
