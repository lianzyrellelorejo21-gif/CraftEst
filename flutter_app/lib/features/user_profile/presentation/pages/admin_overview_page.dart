import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/profile_provider.dart';

class AdminOverviewPage extends ConsumerWidget {
  const AdminOverviewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncOverview = ref.watch(adminOverviewProvider);
    final asyncLowStock = ref.watch(adminLowStockProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Analytics',
            onPressed: () => context.go('/admin/analytics'),
            icon: const Icon(Icons.query_stats_outlined),
          ),
          IconButton(
            tooltip: 'Reports',
            onPressed: () => context.go('/admin/reports'),
            icon: const Icon(Icons.assessment_outlined),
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
          ref.invalidate(adminOverviewProvider);
          ref.invalidate(adminLowStockProvider);
          await Future.wait([
            ref.read(adminOverviewProvider.future),
            ref.read(adminLowStockProvider.future),
          ]);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            asyncOverview.when(
              data: (data) {
                final totals =
                    (data['totals'] as Map?)?.cast<String, dynamic>() ??
                    const {};
                final recentOrders =
                    (data['recent_orders'] as List<dynamic>? ?? const [])
                        .whereType<Map>()
                        .map((e) => Map<String, dynamic>.from(e))
                        .toList();
                final seller = data['seller'];

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Overview',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _KpiCard(
                          title: 'Users',
                          value: '${totals['users'] ?? 0}',
                          icon: Icons.people_alt_outlined,
                        ),
                        _KpiCard(
                          title: 'Orders',
                          value: '${totals['orders'] ?? 0}',
                          icon: Icons.receipt_long_outlined,
                        ),
                        _KpiCard(
                          title: 'Pending',
                          value: '${totals['pending_orders'] ?? 0}',
                          icon: Icons.pending_actions_outlined,
                        ),
                        _KpiCard(
                          title: 'Revenue',
                          value: '₱${totals['delivered_revenue'] ?? 0}',
                          icon: Icons.payments_outlined,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Quick Actions',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                FilledButton.icon(
                                  onPressed: () => context.go('/admin/orders'),
                                  icon: const Icon(Icons.receipt_long),
                                  label: const Text('Manage Orders'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      context.go('/admin/inventory'),
                                  icon: const Icon(Icons.inventory_2_outlined),
                                  label: const Text('Inventory Alerts'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      context.go('/admin/custom-bouquets'),
                                  icon: const Icon(
                                    Icons.local_florist_outlined,
                                  ),
                                  label: const Text('Bouquet Queue'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => context.go('/admin/orders'),
                                  icon: const Icon(
                                    Icons.local_shipping_outlined,
                                  ),
                                  label: const Text('Delivery Tools'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      context.go('/admin/customers'),
                                  icon: const Icon(Icons.people_outline),
                                  label: const Text('Customers'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      context.go('/admin/analytics'),
                                  icon: const Icon(Icons.query_stats_outlined),
                                  label: const Text('Analytics'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => context.go('/admin/reports'),
                                  icon: const Icon(Icons.assessment_outlined),
                                  label: const Text('Reports'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      context.go('/admin/promotions'),
                                  icon: const Icon(Icons.local_offer_outlined),
                                  label: const Text('Promotions'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      context.go('/admin/settings'),
                                  icon: const Icon(Icons.settings_outlined),
                                  label: const Text('Settings'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Card(
                      child: ListTile(
                        title: const Text('Current Seller'),
                        subtitle: seller is Map
                            ? Text(
                                '${seller['first_name'] ?? ''} ${seller['last_name'] ?? ''}\n${seller['email'] ?? ''}',
                              )
                            : const Text('No seller assigned yet'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Recent Orders',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (recentOrders.isEmpty)
                      const Card(
                        child: ListTile(title: Text('No recent orders')),
                      )
                    else
                      ...recentOrders.take(5).map((o) {
                        final status = (o['status'] ?? 'pending').toString();
                        return Card(
                          child: ListTile(
                            title: Text(
                              (o['order_number'] ?? 'Order').toString(),
                            ),
                            subtitle: Text(
                              '${o['first_name'] ?? ''} ${o['last_name'] ?? ''}\n₱${o['total_amount'] ?? 0}',
                            ),
                            trailing: _StatusChip(status: status),
                            isThreeLine: true,
                          ),
                        );
                      }),
                  ],
                );
              },
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Card(
                  child: ListTile(
                    title: const Text('Failed to load dashboard'),
                    subtitle: Text(extractApiError(error)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Low Stock Alerts',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            asyncLowStock.when(
              data: (rows) {
                if (rows.isEmpty) {
                  return const Card(
                    child: ListTile(
                      title: Text('All good'),
                      subtitle: Text('No low-stock products right now.'),
                    ),
                  );
                }
                return Column(
                  children: rows.take(6).map((row) {
                    return Card(
                      child: ListTile(
                        title: Text((row['name'] ?? 'Product').toString()),
                        subtitle: Text(
                          'Available: ${row['available'] ?? 0}  •  Reserved: ${row['reserved_stock'] ?? 0}',
                        ),
                        trailing: const Icon(
                          Icons.warning_amber_rounded,
                          color: Colors.orange,
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
              loading: () => const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
              error: (e, _) => Card(
                child: ListTile(
                  title: const Text('Failed to load low-stock alerts'),
                  subtitle: Text(extractApiError(e)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  final String title;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: (MediaQuery.of(context).size.width - 16 * 2 - 10) / 2,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20),
              const SizedBox(height: 8),
              Text(
                value,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(title),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final normalized = status.toLowerCase();
    final color = switch (normalized) {
      'delivered' => Colors.green,
      'completed' => Colors.green,
      'cancelled' => Colors.red,
      'failed' => Colors.red,
      'out_for_delivery' => Colors.blue,
      'ready' => Colors.teal,
      'processing' => Colors.orange,
      _ => Colors.grey,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.replaceAll('_', ' '),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}
