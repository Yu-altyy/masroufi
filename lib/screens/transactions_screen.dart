import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/ui.dart';
import '../models/financial_transaction.dart';
import '../providers/ledger_provider.dart';
import '../widgets/common.dart';
import 'transaction_form.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});
  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String _query = '', _type = 'all', _category = 'all';
  bool _allMonths = false, _newest = true;
  Future<void> _delete(FinancialTransaction t) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tr(c, 'حذف العملية؟', 'Delete transaction?')),
        content: Text(
          tr(c, 'لا يمكن التراجع عن الحذف.', 'This cannot be undone.'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(tr(c, 'إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(tr(c, 'حذف', 'Delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await context.read<LedgerProvider>().delete(t.id!);
    } catch (_) {
      if (mounted) message(context, 'تعذر الحذف', 'Could not delete');
    }
  }

  int get _filterCount =>
      (_type == 'all' ? 0 : 1) +
      (_category == 'all' ? 0 : 1) +
      (_allMonths ? 1 : 0) +
      (_newest ? 0 : 1);

  Future<void> _showFilters() async {
    FocusManager.instance.primaryFocus?.unfocus();
    var type = _type;
    var category = _category;
    var allMonths = _allMonths;
    var newest = _newest;
    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, update) {
          final cats = type == 'income'
              ? incomeCategories
              : type == 'expense'
              ? expenseCategories
              : [...incomeCategories, ...expenseCategories];
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              24,
              0,
              24,
              24 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.tune_rounded),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        tr(context, 'فلترة العمليات', 'Filter transactions'),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => update(() {
                        type = 'all';
                        category = 'all';
                        allMonths = false;
                        newest = true;
                      }),
                      child: Text(tr(context, 'إعادة ضبط', 'Reset')),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  tr(context, 'نوع العملية', 'Transaction type'),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final item in ['all', 'income', 'expense'])
                      ChoiceChip(
                        avatar: Icon(
                          item == 'all'
                              ? Icons.receipt_long_outlined
                              : item == 'income'
                              ? Icons.south_west
                              : Icons.north_east,
                          size: 18,
                        ),
                        label: Text(
                          item == 'all'
                              ? tr(context, 'الكل', 'All')
                              : item == 'income'
                              ? tr(context, 'الدخل', 'Income')
                              : tr(context, 'المصاريف', 'Expenses'),
                        ),
                        selected: type == item,
                        onSelected: (_) => update(() {
                          type = item;
                          category = 'all';
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<String>(
                  key: ValueKey('$type/$category'),
                  initialValue: category,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: tr(context, 'التصنيف', 'Category'),
                    prefixIcon: const Icon(Icons.category_outlined),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'all',
                      child: Text(
                        tr(context, 'كل التصنيفات', 'All categories'),
                      ),
                    ),
                    for (final c in cats)
                      DropdownMenuItem(
                        value: c.id,
                        child: Text(c.label(context)),
                      ),
                  ],
                  onChanged: (value) => update(() => category = value ?? 'all'),
                ),
                const SizedBox(height: 16),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.calendar_month_outlined),
                  title: Text(tr(context, 'كل الأشهر', 'All months')),
                  subtitle: Text(
                    tr(
                      context,
                      'عرض العمليات من جميع الأشهر',
                      'Include transactions from every month',
                    ),
                  ),
                  value: allMonths,
                  onChanged: (value) => update(() => allMonths = value),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<bool>(
                  key: ValueKey(newest),
                  initialValue: newest,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: tr(context, 'الترتيب', 'Sort order'),
                    prefixIcon: const Icon(Icons.sort_rounded),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: true,
                      child: Text(tr(context, 'الأحدث أولاً', 'Newest first')),
                    ),
                    DropdownMenuItem(
                      value: false,
                      child: Text(tr(context, 'الأقدم أولاً', 'Oldest first')),
                    ),
                  ],
                  onChanged: (value) => update(() => newest = value ?? true),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () => Navigator.pop(sheetContext, true),
                  icon: const Icon(Icons.check_rounded),
                  label: Text(tr(context, 'تطبيق الفلاتر', 'Apply filters')),
                ),
              ],
            ),
          );
        },
      ),
    );
    if (applied == true && mounted) {
      setState(() {
        _type = type;
        _category = category;
        _allMonths = allMonths;
        _newest = newest;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.watch<LedgerProvider>();
    final filtered = (_allMonths ? l.all : l.monthly)
        .where(
          (t) =>
              (_type == 'all' || t.type == _type) &&
              (_category == 'all' || t.category == _category) &&
              t.title.toLowerCase().contains(_query.toLowerCase()),
        )
        .toList();
    if (!_newest) filtered.sort((a, b) => a.date.compareTo(b.date));
    return PageBody(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                onChanged: (s) => setState(() => _query = s.trim()),
                decoration: InputDecoration(
                  hintText: tr(context, 'ابحث عن عملية', 'Search transactions'),
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Badge(
              isLabelVisible: _filterCount > 0,
              label: Text('$_filterCount'),
              child: IconButton.filledTonal(
                tooltip: tr(context, 'فلترة العمليات', 'Filter transactions'),
                onPressed: _showFilters,
                padding: const EdgeInsets.all(16),
                icon: const Icon(Icons.tune_rounded),
              ),
            ),
          ],
        ),
        if (!_allMonths) const MonthSelector(),
        if (_filterCount > 0)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (_type != 'all')
                InputChip(
                  label: Text(
                    _type == 'income'
                        ? tr(context, 'الدخل', 'Income')
                        : tr(context, 'المصاريف', 'Expenses'),
                  ),
                  onDeleted: () => setState(() {
                    _type = 'all';
                    _category = 'all';
                  }),
                ),
              if (_category != 'all')
                InputChip(
                  label: Text(categoryOf(_category).label(context)),
                  onDeleted: () => setState(() => _category = 'all'),
                ),
              if (_allMonths)
                InputChip(
                  avatar: const Icon(Icons.calendar_month_outlined, size: 18),
                  label: Text(tr(context, 'كل الأشهر', 'All months')),
                  onDeleted: () => setState(() => _allMonths = false),
                ),
              if (!_newest)
                InputChip(
                  label: Text(tr(context, 'الأقدم أولاً', 'Oldest first')),
                  onDeleted: () => setState(() => _newest = true),
                ),
            ],
          ),
        SectionTitle(
          tr(context, 'العمليات', 'Transactions'),
          trailing: Text(
            '${filtered.length}',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        if (filtered.isEmpty)
          EmptyState(
            icon: Icons.search_off,
            title: tr(context, 'لا توجد نتائج', 'No results'),
            subtitle: tr(
              context,
              'جرّب تغيير الفلاتر أو إضافة عملية.',
              'Change the filters or add a transaction.',
            ),
          )
        else
          Panel(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                for (final t in filtered)
                  TransactionTile(
                    transaction: t,
                    onTap: () => openTransaction(context, transaction: t),
                    onDelete: () => _delete(t),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
