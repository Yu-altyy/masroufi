import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/ui.dart';
import '../providers/ledger_provider.dart';
import '../widgets/common.dart';
import 'budget_screen.dart';
import 'transaction_form.dart';

class DashboardScreen extends StatelessWidget {
  final VoidCallback onAll;
  const DashboardScreen({super.key, required this.onAll});
  @override
  Widget build(BuildContext context) {
    final l = context.watch<LedgerProvider>();
    return PageBody(
      children: [
        Text(
          tr(
            context,
            'نظّم أموالك، وارتَح أكثر.',
            'Manage your money, live easier.',
          ),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const MonthSelector(),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: const LinearGradient(
              colors: [Color(0xFF064E3B), Color(0xFF059669)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      tr(
                        context,
                        'الرصيد الإجمالي · كل الفترات',
                        'Total balance · all time',
                      ),
                      style: const TextStyle(color: Color(0xFFD1FAE5)),
                    ),
                  ),
                  const Icon(
                    Icons.account_balance_wallet_outlined,
                    color: Colors.white,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  cash(context, l.balance),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Divider(color: Colors.white24),
              Text(
                tr(context, 'صافي التدفق هذا الشهر', 'Monthly net cash flow'),
                style: const TextStyle(color: Color(0xFFD1FAE5)),
              ),
              Text(
                cash(context, l.net),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
            ],
          ),
        ),
        const SummaryRow(),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => openTransaction(context, type: 'income'),
                icon: const Icon(Icons.add),
                label: Text(tr(context, 'إضافة دخل', 'Add income')),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
                onPressed: () => openTransaction(context),
                icon: const Icon(Icons.remove),
                label: Text(tr(context, 'إضافة مصروف', 'Add expense')),
              ),
            ),
          ],
        ),
        const BudgetCard(),
        SectionTitle(
          tr(context, 'آخر العمليات', 'Recent transactions'),
          trailing: TextButton(
            onPressed: onAll,
            child: Text(tr(context, 'عرض الكل', 'View all')),
          ),
        ),
        if (l.monthly.isEmpty)
          EmptyState(
            icon: Icons.receipt_long_outlined,
            title: tr(context, 'لا توجد عمليات', 'No transactions'),
            subtitle: tr(
              context,
              'ابدأ بإضافة دخلك أو أول مصروف.',
              'Start by adding income or your first expense.',
            ),
          )
        else
          Panel(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                for (final t in l.monthly.take(5))
                  TransactionTile(
                    transaction: t,
                    onTap: () => openTransaction(context, transaction: t),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
