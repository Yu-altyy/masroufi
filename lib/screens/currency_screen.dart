import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/ui.dart';
import '../core/money.dart';
import '../providers/currency_provider.dart';
import '../widgets/common.dart';

class CurrencyScreen extends StatefulWidget {
  const CurrencyScreen({super.key});
  @override
  State<CurrencyScreen> createState() => _CurrencyScreenState();
}

class _CurrencyScreenState extends State<CurrencyScreen> {
  final _amount = TextEditingController(text: '1');
  String _source = 'USD', _target = 'EUR';
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<CurrencyProvider>().load();
    });
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<CurrencyProvider>(), data = p.data;
    final codes = data?.rates.keys.toList() ?? <String>[];
    codes.sort();
    final source = codes.contains(_source) ? _source : 'USD';
    final target = codes.contains(_target)
        ? _target
        : codes.firstWhere((c) => c != 'USD', orElse: () => 'USD');
    final normalized = normalizeNumber(_amount.text);
    final amount = RegExp(r'^\d{1,12}(\.\d{1,6})?$').hasMatch(normalized)
        ? double.tryParse(normalized)
        : null;
    double? result;
    if (data != null && amount != null && amount.isFinite && amount >= 0) {
      try {
        result = data.convert(amount, source, target);
      } catch (_) {
        result = null;
      }
    }
    return PageBody(
      children: [
        Text(
          tr(
            context,
            'حوّل العملات باستخدام آخر أسعار الصرف المتاحة.',
            'Convert currencies using the latest available exchange rates.',
          ),
        ),
        if (p.busy) const LinearProgressIndicator(),
        if (p.refreshDeferred)
          Text(
            tr(
              context,
              'التحديث مقيّد مؤقتاً لتجنب الطلبات المتكررة؛ ستبقى آخر الأسعار المتاحة معروضة.',
              'Refresh is temporarily limited to avoid repeated requests; the last available rates are retained.',
            ),
          ),
        if (p.failed)
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(
                    context,
                    'تعذر تحديث الأسعار. تحقق من الاتصال وحاول مجدداً بعد دقيقة.',
                    'Could not refresh rates. Check your connection and retry in a minute.',
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: p.busy ? null : () => p.load(force: true),
                  icon: const Icon(Icons.refresh),
                  label: Text(tr(context, 'إعادة المحاولة', 'Retry')),
                ),
              ],
            ),
          ),
        if (data == null && !p.busy && !p.failed)
          FilledButton(
            onPressed: () => p.load(),
            child: Text(tr(context, 'جلب الأسعار', 'Load rates')),
          ),
        if (data != null) ...[
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: tr(context, 'المبلغ', 'Amount'),
                    errorText: result == null
                        ? tr(
                            context,
                            'أدخل مبلغاً صالحاً',
                            'Enter a valid amount',
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 14),
                _dropdown(
                  context,
                  tr(context, 'من', 'From'),
                  source,
                  codes,
                  (v) => setState(() => _source = v!),
                ),
                Align(
                  alignment: Alignment.center,
                  child: IconButton.filledTonal(
                    onPressed: () => setState(() {
                      _source = target;
                      _target = source;
                    }),
                    icon: const Icon(Icons.swap_vert),
                    tooltip: tr(context, 'تبديل العملات', 'Swap currencies'),
                  ),
                ),
                _dropdown(
                  context,
                  tr(context, 'إلى', 'To'),
                  target,
                  codes,
                  (v) => setState(() => _target = v!),
                ),
                const SizedBox(height: 20),
                Text(
                  tr(context, 'المبلغ بعد التحويل', 'Converted amount'),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  result == null
                      ? '—'
                      : '${NumberFormat.decimalPatternDigits(locale: Localizations.localeOf(context).languageCode, decimalDigits: 2).format(result)} $target',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '1 $source = ${data.convert(1, source, target).toStringAsPrecision(7)} $target',
                ),
              ],
            ),
          ),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.cached || DateTime.now().isAfter(data.nextUpdate)
                      ? tr(
                          context,
                          'آخر أسعار متوفرة (قد تكون قديمة)',
                          'Last available rates (may be stale)',
                        )
                      : tr(
                          context,
                          'أسعار مستلمة من المزود',
                          'Rates received from provider',
                        ),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  '${tr(context, 'آخر تحديث', 'Last updated')}: ${DateFormat.yMMMd(Localizations.localeOf(context).languageCode).add_Hm().format(data.updatedAt.toLocal())}',
                ),
                Text(
                  tr(
                    context,
                    'يحدّث المزود الأسعار عادة مرة يومياً، وليست لحظية.',
                    'Provider rates normally update once daily, not in real time.',
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: p.busy ? null : () => p.load(force: true),
                  icon: const Icon(Icons.refresh),
                  label: Text(tr(context, 'تحديث الأسعار', 'Refresh rates')),
                ),
              ],
            ),
          ),
        ],
        TextButton(
          onPressed: () async {
            try {
              if (!await launchUrl(
                    Uri.parse('https://www.exchangerate-api.com'),
                    mode: LaunchMode.externalApplication,
                  ) &&
                  context.mounted) {
                message(context, 'تعذر فتح الرابط', 'Could not open link');
              }
            } catch (_) {
              if (context.mounted) {
                message(context, 'تعذر فتح الرابط', 'Could not open link');
              }
            }
          },
          child: const Text('Rates By Exchange Rate API'),
        ),
      ],
    );
  }

  Widget _dropdown(
    BuildContext context,
    String label,
    String value,
    List<String> codes,
    ValueChanged<String?> onChange,
  ) => DropdownButtonFormField<String>(
    key: ValueKey('$label:$value'),
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final code in codes)
        DropdownMenuItem(value: code, child: Text(code)),
    ],
    onChanged: onChange,
  );
}
