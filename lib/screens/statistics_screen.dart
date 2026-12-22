import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/ui.dart';
import '../providers/ledger_provider.dart';
import '../widgets/common.dart';

class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ledger = context.watch<LedgerProvider>();
    final categories = ledger.categories.entries.toList();
    final maximum = ledger.income > ledger.expenses
        ? ledger.income
        : ledger.expenses;
    final scheme = Theme.of(context).colorScheme;
    final netColor = ledger.net < 0 ? expenseRed : green;
    return PageBody(
      children: [
        const MonthSelector(),
        Panel(
          child: Row(
            children: [
              CircleAvatar(
                radius: 25,
                backgroundColor: netColor.withValues(alpha: .1),
                child: Icon(
                  Icons.account_balance_wallet_outlined,
                  color: netColor,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(context, 'صافي التدفق المالي', 'Net cash flow'),
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      cash(context, ledger.net),
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: netColor,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SummaryRow(),
        if (maximum == 0)
          EmptyState(
            icon: Icons.bar_chart_rounded,
            title: tr(context, 'لا توجد بيانات', 'No data'),
            subtitle: tr(
              context,
              'ستظهر المقارنة بعد تسجيل العمليات.',
              'The comparison appears after recording transactions.',
            ),
          )
        else
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _heading(
                  context,
                  Icons.bar_chart_rounded,
                  tr(context, 'الدخل مقابل المصاريف', 'Income vs expenses'),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 170,
                  child: BarChart(
                    BarChartData(
                      minY: 0,
                      maxY: maximum.toDouble() * 1.15,
                      alignment: BarChartAlignment.spaceEvenly,
                      gridData: const FlGridData(show: false),
                      borderData: FlBorderData(show: false),
                      titlesData: const FlTitlesData(show: false),
                      barTouchData: BarTouchData(enabled: false),
                      barGroups: [
                        BarChartGroupData(
                          x: 0,
                          barRods: [
                            BarChartRodData(
                              toY: ledger.income.toDouble(),
                              color: green,
                              width: 44,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ],
                        ),
                        BarChartGroupData(
                          x: 1,
                          barRods: [
                            BarChartRodData(
                              toY: ledger.expenses.toDouble(),
                              color: expenseRed,
                              width: 44,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  textDirection: TextDirection.ltr,
                  children: [
                    Expanded(
                      child: _legend(
                        context,
                        green,
                        tr(context, 'الدخل', 'Income'),
                        ledger.income,
                      ),
                    ),
                    Expanded(
                      child: _legend(
                        context,
                        expenseRed,
                        tr(context, 'المصاريف', 'Expenses'),
                        ledger.expenses,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        if (categories.isEmpty)
          EmptyState(
            icon: Icons.donut_large,
            title: tr(context, 'لا توجد مصاريف', 'No expenses'),
            subtitle: tr(
              context,
              'أضف مصروفاً لرؤية توزيعه.',
              'Add expenses to see the breakdown.',
            ),
          )
        else
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _heading(
                  context,
                  Icons.donut_large_rounded,
                  tr(context, 'توزيع المصاريف', 'Expense breakdown'),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 208,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        PieChartData(
                          centerSpaceRadius: 72,
                          sectionsSpace: 3,
                          pieTouchData: PieTouchData(enabled: false),
                          sections: [
                            for (final entry in categories)
                              PieChartSectionData(
                                value: entry.value.toDouble(),
                                color: categoryOf(entry.key).color,
                                radius: 25,
                                showTitle: false,
                              ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 130,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              tr(context, 'إجمالي المصاريف', 'Total expenses'),
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                            const SizedBox(height: 6),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                cash(context, ledger.expenses),
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer.withValues(alpha: .4),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.trending_up_rounded,
                        size: 20,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${tr(context, 'الأعلى إنفاقاً', 'Top spending')}: ${categoryOf(categories.first.key).label(context)}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                for (var index = 0; index < categories.length; index++) ...[
                  if (index > 0) const SizedBox(height: 20),
                  _categoryRow(context, categories[index], ledger.expenses),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _heading(BuildContext context, IconData icon, String title) => Row(
    children: [
      Icon(icon, color: Theme.of(context).colorScheme.primary, size: 22),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
    ],
  );

  Widget _legend(BuildContext context, Color color, String label, int amount) =>
      Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Flexible(child: Text(label, textAlign: TextAlign.center)),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            cash(context, amount),
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      );

  Widget _categoryRow(
    BuildContext context,
    MapEntry<String, int> entry,
    int total,
  ) {
    final category = categoryOf(entry.key);
    final proportion = entry.value / total;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: category.color.withValues(alpha: .1),
          child: Icon(category.icon, color: category.color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      category.label(context),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${(proportion * 100).toStringAsFixed(1)}%',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                cash(context, entry.value),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 9),
              LinearProgressIndicator(
                value: proportion,
                minHeight: 5,
                borderRadius: BorderRadius.circular(6),
                color: category.color,
                backgroundColor: category.color.withValues(alpha: .1),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
