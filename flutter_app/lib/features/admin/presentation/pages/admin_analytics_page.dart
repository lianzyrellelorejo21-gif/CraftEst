import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/services/api_service.dart';
import '../widgets/admin_ui.dart';

final analyticsDaysProvider = StateProvider<int>((ref) => 30);

final adminSalesAnalyticsProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  final dio = ref.watch(dioProvider);
  final days = ref.watch(analyticsDaysProvider);
  final res = await dio.get<Map<String, dynamic>>(
    '/admin/analytics/sales',
    queryParameters: {'days': days},
  );
  return res.data ?? <String, dynamic>{};
});

final adminFlowerAnalyticsProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get<Map<String, dynamic>>(
    '/admin/analytics/flowers',
    queryParameters: {'limit': 10},
  );
  return res.data ?? <String, dynamic>{};
});

class AdminAnalyticsPage extends ConsumerStatefulWidget {
  const AdminAnalyticsPage({super.key});

  @override
  ConsumerState<AdminAnalyticsPage> createState() => _AdminAnalyticsPageState();
}

class _AdminAnalyticsPageState extends ConsumerState<AdminAnalyticsPage> {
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
    final days = ref.watch(analyticsDaysProvider);
    final asyncSales = ref.watch(adminSalesAnalyticsProvider);
    final asyncFlowers = ref.watch(adminFlowerAnalyticsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
        actions: [
          IconButton(
            tooltip: 'Open Reports',
            onPressed: () => context.go('/admin/reports'),
            icon: const Icon(Icons.assessment_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(adminSalesAnalyticsProvider);
          ref.invalidate(adminFlowerAnalyticsProvider);
          await Future.wait([
            ref.read(adminSalesAnalyticsProvider.future),
            ref.read(adminFlowerAnalyticsProvider.future),
          ]);
        },
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            const AdminPageHeader(
              title: 'Analytics Workspace',
              subtitle:
                  'Monitor financial performance, operations health, customer mix, and risk.',
              icon: Icons.query_stats_outlined,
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
            const SizedBox(height: 8),
            Row(
              children: [
                const Text('Range:'),
                const SizedBox(width: 8),
                DropdownButton<int>(
                  value: days,
                  items: const [
                    DropdownMenuItem(value: 7, child: Text('7 days')),
                    DropdownMenuItem(value: 30, child: Text('30 days')),
                    DropdownMenuItem(value: 90, child: Text('90 days')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      ref.read(analyticsDaysProvider.notifier).state = v;
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            asyncSales.when(
              data: (data) {
                final summary =
                    (data['summary'] as Map?)?.cast<String, dynamic>() ??
                    const {};
                final split =
                    (data['split'] as Map?)?.cast<String, dynamic>() ??
                    const {};
                final trend = (data['trend'] as List<dynamic>? ?? const [])
                    .whereType<Map>()
                    .map((e) => Map<String, dynamic>.from(e))
                    .toList();
                final totalOrders =
                    int.tryParse('${summary['total_orders'] ?? 0}') ?? 0;
                final successfulOrders =
                    int.tryParse('${summary['successful_orders'] ?? 0}') ?? 0;
                final failedOrders = totalOrders - successfulOrders;
                final failRate = totalOrders == 0
                    ? 0.0
                    : (failedOrders / totalOrders) * 100;

                final maxRevenue = trend.fold<double>(
                  1,
                  (m, e) =>
                      ((double.tryParse((e['revenue'] ?? '0').toString()) ??
                              0) >
                          m)
                      ? (double.tryParse((e['revenue'] ?? '0').toString()) ?? 0)
                      : m,
                );

                if (_section == 'financial') {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AdminSectionTitle('Financial KPIs'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _MetricCard(
                            title: 'Total Revenue',
                            value: 'PHP ${summary['total_revenue'] ?? 0}',
                          ),
                          _MetricCard(
                            title: 'Total Orders',
                            value: '$totalOrders',
                          ),
                          _MetricCard(
                            title: 'Avg Order Value',
                            value: 'PHP ${summary['average_order_value'] ?? 0}',
                          ),
                          _MetricCard(
                            title: 'Successful Orders',
                            value: '$successfulOrders',
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const AdminSectionTitle('Revenue Trend'),
                      if (trend.isEmpty)
                        const AdminEmptyStateCard(
                          title: 'No trend data',
                          subtitle: 'Try a wider date range.',
                        )
                      else
                        ...trend.map((row) {
                          final revenue =
                              double.tryParse(
                                (row['revenue'] ?? '0').toString(),
                              ) ??
                              0;
                          final ratio = (revenue / maxRevenue)
                              .clamp(0, 1)
                              .toDouble();
                          return Card(
                            child: ListTile(
                              title: Text((row['date'] ?? '-').toString()),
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

                if (_section == 'operations') {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AdminSectionTitle('Operational Throughput'),
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.receipt_long_outlined),
                          title: Text('Orders Processed: $totalOrders'),
                          subtitle: Text(
                            'Successful: $successfulOrders | Failed/Unfinished: $failedOrders',
                          ),
                        ),
                      ),
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.assessment_outlined),
                          title: const Text('Need drill-down report?'),
                          subtitle: const Text(
                            'Open Reports for date-filtered daily totals.',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.go('/admin/reports'),
                        ),
                      ),
                    ],
                  );
                }

                if (_section == 'customer') {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AdminSectionTitle('Customer Order Mix'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _MetricCard(
                            title: 'Custom Orders',
                            value: '${split['custom_orders'] ?? 0}',
                          ),
                          _MetricCard(
                            title: 'Regular Orders',
                            value: '${split['regular_orders'] ?? 0}',
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const AdminInlineHint(
                        'Use this split to decide promo strategy for regular vs custom bouquet buyers.',
                      ),
                    ],
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AdminSectionTitle('Risk Indicators'),
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.warning_amber_outlined),
                        title: Text(
                          'Potential Failed/Unfinished Orders: $failedOrders',
                        ),
                        subtitle: Text(
                          'Estimated risk rate: ${failRate.toStringAsFixed(1)}%',
                        ),
                      ),
                    ),
                    const AdminInlineHint(
                      'If risk grows, review pending/failed flows in Orders and COD confirmation.',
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
                  title: const Text('Failed to load sales analytics'),
                  subtitle: Text(_err(e)),
                ),
              ),
            ),
            const SizedBox(height: 12),
            asyncFlowers.when(
              data: (data) {
                if (_section != 'operations' && _section != 'customer') {
                  return const SizedBox.shrink();
                }

                final products =
                    (data['products'] as List<dynamic>? ?? const [])
                        .whereType<Map>()
                        .map((e) => Map<String, dynamic>.from(e))
                        .toList();
                final flowers = (data['flowers'] as List<dynamic>? ?? const [])
                    .whereType<Map>()
                    .map((e) => Map<String, dynamic>.from(e))
                    .toList();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AdminSectionTitle('Top Products'),
                    if (products.isEmpty)
                      const AdminEmptyStateCard(
                        title: 'No product sales yet',
                        subtitle:
                            'Top-selling products will appear after completed sales.',
                      )
                    else
                      ...products.map(
                        (p) => Card(
                          child: ListTile(
                            title: Text((p['item_name'] ?? '-').toString()),
                            subtitle: Text(
                              'Units: ${p['units_sold'] ?? 0} | Revenue: PHP ${p['revenue'] ?? 0}',
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 10),
                    const AdminSectionTitle('Top Flowers (Custom Bouquets)'),
                    if (flowers.isEmpty)
                      const AdminEmptyStateCard(
                        title: 'No custom bouquet flower sales yet',
                        subtitle:
                            'Flower sales will appear once bouquet orders are completed.',
                      )
                    else
                      ...flowers.map(
                        (f) => Card(
                          child: ListTile(
                            title: Text((f['item_name'] ?? '-').toString()),
                            subtitle: Text(
                              'Stems: ${f['units_sold'] ?? 0} | Revenue: PHP ${f['revenue'] ?? 0}',
                            ),
                          ),
                        ),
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
                  title: const Text('Failed to load top sales items'),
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

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.title, required this.value});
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
