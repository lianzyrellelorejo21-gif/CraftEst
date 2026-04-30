import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/services/api_service.dart';
import '../widgets/admin_ui.dart';

final reportsFromDateProvider = StateProvider<DateTime?>((ref) => null);
final reportsToDateProvider = StateProvider<DateTime?>((ref) => null);

final adminRevenueReportProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  final dio = ref.watch(dioProvider);
  final from = ref.watch(reportsFromDateProvider);
  final to = ref.watch(reportsToDateProvider);
  final qp = <String, dynamic>{};
  if (from != null) qp['from'] = _fmtDate(from);
  if (to != null) qp['to'] = _fmtDate(to);
  final res = await dio.get<Map<String, dynamic>>(
    '/admin/reports/revenue',
    queryParameters: qp,
  );
  return res.data ?? <String, dynamic>{};
});

String _fmtDate(DateTime d) {
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$y-$m-$day';
}

class AdminReportsPage extends ConsumerStatefulWidget {
  const AdminReportsPage({super.key});

  @override
  ConsumerState<AdminReportsPage> createState() => _AdminReportsPageState();
}

class _AdminReportsPageState extends ConsumerState<AdminReportsPage> {
  String _section = 'financial';

  String _err(Object e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['error'] is String)
        return data['error'] as String;
      return e.message ?? 'Request failed';
    }
    return 'Something went wrong';
  }

  Future<void> _pickDate({
    required BuildContext context,
    required WidgetRef ref,
    required bool isFrom,
  }) async {
    final current = isFrom
        ? ref.read(reportsFromDateProvider)
        : ref.read(reportsToDateProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked == null) return;
    if (isFrom) {
      ref.read(reportsFromDateProvider.notifier).state = picked;
    } else {
      ref.read(reportsToDateProvider.notifier).state = picked;
    }
  }

  void _setPreset(WidgetRef ref, int days) {
    final to = DateTime.now();
    final from = to.subtract(Duration(days: days - 1));
    ref.read(reportsFromDateProvider.notifier).state = from;
    ref.read(reportsToDateProvider.notifier).state = to;
  }

  Widget _sectionChip(String keyValue, String label, IconData icon) {
    return ChoiceChip(
      selected: _section == keyValue,
      avatar: Icon(icon, size: 16),
      label: Text(label),
      onSelected: (_) => setState(() => _section = keyValue),
    );
  }

  @override
  Widget build(BuildContext context) {
    final from = ref.watch(reportsFromDateProvider);
    final to = ref.watch(reportsToDateProvider);
    final asyncReport = ref.watch(adminRevenueReportProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
        actions: [
          IconButton(
            tooltip: 'Open Analytics',
            onPressed: () => context.go('/admin/analytics'),
            icon: const Icon(Icons.query_stats_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(adminRevenueReportProvider);
          await ref.read(adminRevenueReportProvider.future);
        },
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            const AdminPageHeader(
              title: 'Reports Workspace',
              subtitle:
                  'Generate period reports for finance close, operations review, and risk checks.',
              icon: Icons.assessment_outlined,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _sectionChip('financial', 'Financial', Icons.payments_outlined),
                _sectionChip(
                  'operations',
                  'Operations',
                  Icons.settings_suggest_outlined,
                ),
                _sectionChip('customer', 'Customer', Icons.people_outline),
                _sectionChip('risk', 'Risk', Icons.warning_amber_outlined),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () =>
                      _pickDate(context: context, ref: ref, isFrom: true),
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: Text('From: ${from == null ? 'Any' : _fmtDate(from)}'),
                ),
                OutlinedButton.icon(
                  onPressed: () =>
                      _pickDate(context: context, ref: ref, isFrom: false),
                  icon: const Icon(Icons.event_outlined),
                  label: Text('To: ${to == null ? 'Any' : _fmtDate(to)}'),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    ref.read(reportsFromDateProvider.notifier).state = null;
                    ref.read(reportsToDateProvider.notifier).state = null;
                  },
                  icon: const Icon(Icons.restart_alt_outlined),
                  label: const Text('Clear'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  label: const Text('Last 7 days'),
                  onPressed: () => _setPreset(ref, 7),
                ),
                ActionChip(
                  label: const Text('Last 30 days'),
                  onPressed: () => _setPreset(ref, 30),
                ),
                ActionChip(
                  label: const Text('Last 90 days'),
                  onPressed: () => _setPreset(ref, 90),
                ),
              ],
            ),
            const SizedBox(height: 10),
            asyncReport.when(
              data: (data) {
                final totals =
                    (data['totals'] as Map?)?.cast<String, dynamic>() ??
                    const {};
                final rows = (data['data'] as List<dynamic>? ?? const [])
                    .whereType<Map>()
                    .map((e) => Map<String, dynamic>.from(e))
                    .toList();
                final totalOrders =
                    int.tryParse('${totals['total_orders'] ?? 0}') ?? 0;
                final totalRevenue =
                    double.tryParse('${totals['total_revenue'] ?? 0}') ?? 0.0;
                final avgDailyRevenue = rows.isEmpty
                    ? 0.0
                    : totalRevenue / rows.length;
                final maxRevenue = rows.fold<double>(1, (m, row) {
                  final r = double.tryParse('${row['revenue'] ?? 0}') ?? 0;
                  return r > m ? r : m;
                });

                if (_section == 'financial') {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AdminSectionTitle('Financial Summary'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _ReportMetric(
                            title: 'Total Revenue',
                            value: 'PHP ${totals['total_revenue'] ?? 0}',
                          ),
                          _ReportMetric(
                            title: 'Total Orders',
                            value: '$totalOrders',
                          ),
                          _ReportMetric(
                            title: 'Avg Daily Revenue',
                            value: 'PHP ${avgDailyRevenue.toStringAsFixed(2)}',
                          ),
                        ],
                      ),
                    ],
                  );
                }

                if (_section == 'operations') {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AdminSectionTitle('Daily Breakdown'),
                      if (rows.isEmpty)
                        const AdminEmptyStateCard(
                          title: 'No report data for selected range',
                          subtitle: 'Try another date range.',
                        )
                      else
                        ...rows.map((row) {
                          final revenue =
                              double.tryParse('${row['revenue'] ?? 0}') ?? 0;
                          final ratio = (revenue / maxRevenue)
                              .clamp(0, 1)
                              .toDouble();
                          return Card(
                            child: ListTile(
                              title: Text('${row['date'] ?? '-'}'),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Orders: ${row['orders'] ?? 0} | Revenue: PHP ${row['revenue'] ?? 0}',
                                  ),
                                  const SizedBox(height: 6),
                                  LinearProgressIndicator(value: ratio),
                                ],
                              ),
                              isThreeLine: true,
                            ),
                          );
                        }),
                    ],
                  );
                }

                if (_section == 'customer') {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AdminSectionTitle('Customer Revenue Lens'),
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.people_outline),
                          title: const Text('Customer behavior proxy'),
                          subtitle: Text(
                            'Use daily order count trends to estimate customer demand changes ($totalOrders orders in selected period).',
                          ),
                        ),
                      ),
                      const AdminInlineHint(
                        'For deeper customer segmentation, combine this with Customers page + Analytics customer mix.',
                      ),
                    ],
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AdminSectionTitle('Risk Checks'),
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.warning_amber_outlined),
                        title: const Text('Revenue volatility'),
                        subtitle: Text(
                          rows.isEmpty
                              ? 'No data to evaluate volatility.'
                              : 'Highest day: PHP ${maxRevenue.toStringAsFixed(2)} | Avg/day: PHP ${avgDailyRevenue.toStringAsFixed(2)}',
                        ),
                      ),
                    ),
                    const AdminInlineHint(
                      'If volatility is high, verify promo timing, stock issues, and failed payment trends.',
                    ),
                  ],
                );
              },
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Card(
                child: ListTile(
                  title: const Text('Failed to load revenue reports'),
                  subtitle: Text(_err(e)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportMetric extends StatelessWidget {
  const _ReportMetric({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: (MediaQuery.of(context).size.width - 12 * 2 - 8) / 2,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(title),
            ],
          ),
        ),
      ),
    );
  }
}
