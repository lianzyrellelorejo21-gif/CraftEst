import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/services/api_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/profile_provider.dart';

final sellerBouquetSummaryProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get<Map<String, dynamic>>(
    '/seller/custom-bouquets/summary',
  );
  return res.data ?? <String, dynamic>{};
});

final sellerRecentBouquetsProvider = FutureProvider<List<Map<String, dynamic>>>(
  (ref) async {
    final dio = ref.watch(dioProvider);
    final res = await dio.get<Map<String, dynamic>>(
      '/seller/custom-bouquets',
      queryParameters: {'limit': 8},
    );
    final list = (res.data?['data'] as List<dynamic>? ?? const []);
    return list
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  },
);

class SellerOverviewPage extends ConsumerWidget {
  const SellerOverviewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncOverview = ref.watch(sellerOverviewProvider);
    final asyncSummary = ref.watch(sellerBouquetSummaryProvider);
    final asyncRecent = ref.watch(sellerRecentBouquetsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Seller Operations'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () async {
              ref.invalidate(sellerOverviewProvider);
              ref.invalidate(sellerBouquetSummaryProvider);
              ref.invalidate(sellerRecentBouquetsProvider);
              await Future.wait([
                ref.read(sellerOverviewProvider.future),
                ref.read(sellerBouquetSummaryProvider.future),
                ref.read(sellerRecentBouquetsProvider.future),
              ]);
            },
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: () async {
              await ref.read(sessionProvider.notifier).signOut();
              if (context.mounted) {
                context.go('/login');
              }
            },
            icon: const Icon(Icons.logout_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(sellerOverviewProvider);
          ref.invalidate(sellerBouquetSummaryProvider);
          ref.invalidate(sellerRecentBouquetsProvider);
          await Future.wait([
            ref.read(sellerOverviewProvider.future),
            ref.read(sellerBouquetSummaryProvider.future),
            ref.read(sellerRecentBouquetsProvider.future),
          ]);
        },
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Card(
              child: ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.storefront_outlined),
                ),
                title: const Text('Seller Dashboard'),
                subtitle: const Text(
                  'Track production queue, low stock, and today performance.',
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Today Focus',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            asyncOverview.when(
              data: (data) {
                final totals =
                    (data['totals'] as Map?)?.cast<String, dynamic>() ??
                    const {};
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _MetricCard(
                      title: 'Today Orders',
                      value: '${totals['today_orders'] ?? 0}',
                    ),
                    _MetricCard(
                      title: 'Pending',
                      value: '${totals['pending_orders'] ?? 0}',
                    ),
                    _MetricCard(
                      title: 'Revenue',
                      value: 'PHP ${totals['today_revenue'] ?? 0}',
                    ),
                    _MetricCard(
                      title: 'Low Stock',
                      value: '${totals['low_stock_products'] ?? 0}',
                    ),
                    _MetricCard(
                      title: 'Custom Queue',
                      value: '${totals['custom_bouquets_in_queue'] ?? 0}',
                    ),
                    _MetricCard(
                      title: 'Active Products',
                      value: '${totals['active_products'] ?? 0}',
                    ),
                  ],
                );
              },
              loading: () => const Card(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
              error: (error, _) => Card(
                child: ListTile(
                  title: const Text('Failed to load overview'),
                  subtitle: Text(extractApiError(error)),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Bouquet Pipeline',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            asyncSummary.when(
              data: (data) {
                final statusCounts =
                    (data['status_counts'] as Map?)?.cast<String, dynamic>() ??
                    const {};
                final urgentQueue = (data['urgent_queue'] ?? 0).toString();
                const statuses = <String>[
                  'pending',
                  'acknowledged',
                  'in_progress',
                  'quality_check',
                  'approved',
                  'ready_for_delivery',
                  'out_for_delivery',
                  'delivered',
                ];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.local_florist_outlined),
                            const SizedBox(width: 8),
                            Text(
                              'Urgent Queue: $urgentQueue',
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: statuses.map((s) {
                            final label = s.replaceAll('_', ' ');
                            final count = statusCounts[s] ?? 0;
                            return Chip(label: Text('$label: $count'));
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                );
              },
              loading: () => const Card(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
              error: (error, _) => Card(
                child: ListTile(
                  title: const Text('Failed to load bouquet pipeline'),
                  subtitle: Text(extractApiError(error)),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Action Queue',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            asyncRecent.when(
              data: (rows) {
                if (rows.isEmpty) {
                  return const Card(
                    child: ListTile(
                      title: Text('No custom bouquet orders yet'),
                      subtitle: Text(
                        'Orders will appear here once customers place them.',
                      ),
                    ),
                  );
                }
                return Column(
                  children: rows.map((row) {
                    final orderNumber = row['order_number'] ?? 'N/A';
                    final status = '${row['status'] ?? '-'}'.replaceAll(
                      '_',
                      ' ',
                    );
                    final customer =
                        '${row['first_name'] ?? ''} ${row['last_name'] ?? ''}'
                            .trim();
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.assignment_outlined),
                        title: Text('Order #$orderNumber'),
                        subtitle: Text(
                          '${row['design_name'] ?? 'Custom Bouquet'}\n'
                          'Status: $status\n'
                          'Customer: ${customer.isEmpty ? '-' : customer}',
                        ),
                        isThreeLine: true,
                      ),
                    );
                  }).toList(),
                );
              },
              loading: () => const Card(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
              error: (error, _) => Card(
                child: ListTile(
                  title: const Text('Failed to load queue items'),
                  subtitle: Text(extractApiError(error)),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: () async {
                await ref.read(sessionProvider.notifier).signOut();
                if (context.mounted) {
                  context.go('/login');
                }
              },
              icon: const Icon(Icons.logout_outlined),
              label: const Text('Logout Seller Session'),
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
      width: (MediaQuery.of(context).size.width - 14 * 2 - 8) / 2,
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
