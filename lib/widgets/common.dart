import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../core/ui.dart';
import '../models/financial_transaction.dart';
import '../providers/ledger_provider.dart';

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(padding: padding, child: child),
  );
}

class PageBody extends StatelessWidget {
  final List<Widget> children;
  const PageBody({super.key, required this.children});
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final child in children)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: child,
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const SectionTitle(this.title, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      if (trailing != null) trailing!,
    ],
  );
}

class MonthSelector extends StatelessWidget {
  const MonthSelector({super.key});
  @override
  Widget build(BuildContext context) {
    final ledger = context.watch<LedgerProvider>();
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          IconButton(
            tooltip: tr(context, 'الشهر السابق', 'Previous month'),
            onPressed: ledger.busy ? null : () => ledger.changeMonth(-1),
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Text(
              DateFormat.yMMMM(
                Localizations.localeOf(context).languageCode,
              ).format(ledger.month),
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          IconButton(
            tooltip: tr(context, 'الشهر التالي', 'Next month'),
            onPressed: ledger.busy ? null : () => ledger.changeMonth(1),
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });
  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      children: [
        const SizedBox(height: 12),
        Icon(icon, size: 44, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
      ],
    ),
  );
}

class TransactionTile extends StatelessWidget {
  final FinancialTransaction transaction;
  final VoidCallback? onTap, onDelete;
  const TransactionTile({
    super.key,
    required this.transaction,
    this.onTap,
    this.onDelete,
  });
  @override
  Widget build(BuildContext context) {
    final c = categoryOf(transaction.category);
    final income = transaction.type == 'income';
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      leading: CircleAvatar(
        backgroundColor: c.color.withValues(alpha: .12),
        foregroundColor: c.color,
        child: Icon(c.icon),
      ),
      title: Text(
        transaction.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        '${c.label(context)} · ${dayLabel(context, transaction.date)}',
        maxLines: 2,
      ),
      onTap: onTap,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 126),
            child: Text(
              '${income ? '+' : '−'} ${cash(context, transaction.amountMinor)}',
              textAlign: TextAlign.end,
              style: TextStyle(
                color: income ? green : expenseRed,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (onDelete != null)
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'edit') onTap?.call();
                if (v == 'delete') onDelete?.call();
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'edit',
                  child: Text(tr(context, 'تعديل', 'Edit')),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(tr(context, 'حذف', 'Delete')),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class SummaryRow extends StatelessWidget {
  const SummaryRow({super.key});
  @override
  Widget build(BuildContext context) {
    final l = context.watch<LedgerProvider>();
    return Row(
      children: [
        Expanded(
          child: _summary(
            context,
            tr(context, 'الدخل', 'Income'),
            l.income,
            Icons.south_west,
            green,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _summary(
            context,
            tr(context, 'المصاريف', 'Expenses'),
            l.expenses,
            Icons.north_east,
            expenseRed,
          ),
        ),
      ],
    );
  }

  Widget _summary(
    BuildContext c,
    String title,
    int value,
    IconData icon,
    Color color,
  ) => Panel(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 17,
          backgroundColor: color.withValues(alpha: .12),
          foregroundColor: color,
          child: Icon(icon, size: 18),
        ),
        const SizedBox(height: 9),
        Text(title, style: Theme.of(c).textTheme.bodyMedium),
        const SizedBox(height: 5),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            cash(c, value),
            style: Theme.of(
              c,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    ),
  );
}
