import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'admin_orders_page.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../user_profile/presentation/providers/profile_provider.dart';
import '../widgets/admin_ui.dart';

class AdminOverviewPage extends ConsumerStatefulWidget {
  const AdminOverviewPage({super.key});

  @override
  ConsumerState<AdminOverviewPage> createState() => _AdminOverviewPageState();
}

class _AdminOverviewPageState extends ConsumerState<AdminOverviewPage> {
  Timer? _refreshTimer;
  DateTime _lastUpdated = DateTime.now();
  bool _refreshing = false;
  String _focus = 'operations';

  @override
  void initState() {
    super.initState();
    _refreshTimer = Timer.periodic(const Duration(seconds: 45), (_) {
      _refreshAll();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  String _formattedTime(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final ss = dt.second.toString().padLeft(2, '0');
    return '$hh:$mm:$ss';
  }

  Widget _focusChip(String keyValue, String label, IconData icon) {
    return ChoiceChip(
      selected: _focus == keyValue,
      avatar: Icon(icon, size: 16),
      label: Text(label),
      onSelected: (_) => setState(() => _focus = keyValue),
    );
  }

  Future<void> _refreshAll() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      ref.invalidate(adminOverviewProvider);
      ref.invalidate(adminTodaySummaryProvider);
      ref.invalidate(adminLowStockProvider);
      ref.invalidate(adminAttentionProvider);
      ref.invalidate(adminOrderPipelineProvider);
      await Future.wait([
        ref.read(adminOverviewProvider.future),
        ref.read(adminTodaySummaryProvider.future),
        ref.read(adminLowStockProvider.future),
        ref.read(adminAttentionProvider.future),
        ref.read(adminOrderPipelineProvider.future),
      ]);
      if (mounted) {
        setState(() => _lastUpdated = DateTime.now());
      }
    } finally {
      _refreshing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncOverview = ref.watch(adminOverviewProvider);
    final asyncToday = ref.watch(adminTodaySummaryProvider);
    final asyncLowStock = ref.watch(adminLowStockProvider);
    final asyncAttention = ref.watch(adminAttentionProvider);
    final asyncPipeline = ref.watch(adminOrderPipelineProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Reports',
            onPressed: () => context.go('/admin/reports'),
            icon: const Icon(Icons.assessment_outlined),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: _refreshAll,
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
        onRefresh: _refreshAll,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
          children: [
            const AdminPageHeader(
              title: 'Control Center',
              subtitle:
                  'Monitor operations, finance, inventory, and customer flow in one place.',
              icon: Icons.admin_panel_settings_outlined,
            ),
            const SizedBox(height: 8),
            AdminInlineHint('Last synced: ${_formattedTime(_lastUpdated)}'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _focusChip(
                  'operations',
                  'Operations',
                  Icons.settings_suggest_outlined,
                ),
                _focusChip('finance', 'Finance', Icons.payments_outlined),
                _focusChip('support', 'Support', Icons.support_agent_outlined),
                _focusChip('security', 'Security', Icons.security_outlined),
              ],
            ),
            const SizedBox(height: 12),
            const AdminSectionTitle('Today Summary'),
            asyncToday.when(
              data: (data) {
                final today =
                    (data['today'] as Map?)?.cast<String, dynamic>() ??
                    const {};
                final lowStockCount = asyncLowStock.valueOrNull?.length ?? 0;
                return GridView.count(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: 1.28,
                  children: [
                    _KpiCard(
                      title: 'Orders Today',
                      value: '${today['orders'] ?? 0}',
                      icon: Icons.today_outlined,
                    ),
                    _KpiCard(
                      title: 'Pending',
                      value: '${today['pending_orders'] ?? 0}',
                      icon: Icons.pending_actions_outlined,
                    ),
                    _KpiCard(
                      title: 'Revenue Today',
                      value: 'PHP ${today['revenue'] ?? 0}',
                      icon: Icons.payments_outlined,
                    ),
                    _KpiCard(
                      title: 'Low Stock',
                      value: '$lowStockCount',
                      icon: Icons.warning_amber_rounded,
                    ),
                  ],
                );
              },
              loading: () => const _LoaderCard(),
              error: (e, _) => AdminErrorCard(extractApiError(e)),
            ),
            const SizedBox(height: 14),
            const AdminSectionTitle('Command Center'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => context.go('/admin/orders'),
                            icon: const Icon(Icons.receipt_long),
                            label: const Text('Orders Board'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => context.go('/admin/inventory'),
                            icon: const Icon(Icons.inventory_2_outlined),
                            label: const Text('Inventory'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _ActionTile(
                          icon: Icons.local_offer_outlined,
                          label: 'Promotions',
                          onTap: () => context.go('/admin/promotions'),
                        ),
                        _ActionTile(
                          icon: Icons.people_outline,
                          label: 'Customers',
                          onTap: () => context.go('/admin/customers'),
                        ),
                        _ActionTile(
                          icon: Icons.local_florist_outlined,
                          label: 'Bouquets',
                          onTap: () => context.go('/admin/custom-bouquets'),
                        ),
                        _ActionTile(
                          icon: Icons.query_stats_outlined,
                          label: 'Analytics',
                          onTap: () => context.go('/admin/analytics'),
                        ),
                        _ActionTile(
                          icon: Icons.assessment_outlined,
                          label: 'Reports',
                          onTap: () => context.go('/admin/reports'),
                        ),
                        _ActionTile(
                          icon: Icons.settings_outlined,
                          label: 'Settings',
                          onTap: () => context.go('/admin/settings'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (_focus == 'operations') ...[
              const AdminSectionTitle('Urgent Alerts'),
              asyncAttention.when(
                data: (attention) {
                  final lowStock = asyncLowStock.valueOrNull?.length ?? 0;
                  final stuckPending = attention['stuck_pending'] ?? 0;
                  final codUnconfirmed = attention['cod_unconfirmed'] ?? 0;

                  if (lowStock == 0 &&
                      stuckPending == 0 &&
                      codUnconfirmed == 0) {
                    return const AdminEmptyStateCard(
                      title: 'No urgent issues',
                      subtitle: 'Operations look healthy right now.',
                      icon: Icons.verified_outlined,
                    );
                  }

                  return Column(
                    children: [
                      if (lowStock > 0)
                        _AlertTile(
                          icon: Icons.inventory_2_outlined,
                          title: '$lowStock item(s) need restocking',
                          subtitle:
                              'Prevent missed orders due to low inventory.',
                          actionLabel: 'Open Stock',
                          onTap: () => context.go('/admin/inventory'),
                        ),
                      if (stuckPending > 0)
                        _AlertTile(
                          icon: Icons.schedule_outlined,
                          title:
                              '$stuckPending pending order(s) older than 2 hours',
                          subtitle: 'Review and process to avoid delays.',
                          actionLabel: 'Open Orders',
                          onTap: () => context.go('/admin/orders'),
                        ),
                      if (codUnconfirmed > 0)
                        _AlertTile(
                          icon: Icons.payments_outlined,
                          title:
                              '$codUnconfirmed COD collection(s) unconfirmed',
                          subtitle:
                              'Verify payment records for delivered orders.',
                          actionLabel: 'Open Orders',
                          onTap: () => context.go('/admin/orders'),
                        ),
                    ],
                  );
                },
                loading: () => const _LoaderCard(),
                error: (e, _) => AdminErrorCard(extractApiError(e)),
              ),
              const SizedBox(height: 14),
              const AdminSectionTitle('Order Pipeline'),
              asyncPipeline.when(
                data: (counts) {
                  const statuses = <String>[
                    'pending',
                    'processing',
                    'ready',
                    'out_for_delivery',
                    'delivered',
                  ];
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: statuses.map((status) {
                          final label = status.replaceAll('_', ' ');
                          final count = counts[status] ?? 0;
                          return ActionChip(
                            avatar: CircleAvatar(
                              radius: 11,
                              child: Text(
                                '$count',
                                style: const TextStyle(fontSize: 11),
                              ),
                            ),
                            label: Text(label),
                            onPressed: () {
                              ref
                                      .read(
                                        adminOrdersStatusFilterProvider
                                            .notifier,
                                      )
                                      .state =
                                  status;
                              context.go('/admin/orders');
                            },
                          );
                        }).toList(),
                      ),
                    ),
                  );
                },
                loading: () => const _LoaderCard(),
                error: (e, _) => AdminErrorCard(extractApiError(e)),
              ),
            ],
            if (_focus == 'finance') ...[
              const AdminSectionTitle('Financial Snapshot'),
              asyncOverview.when(
                data: (data) {
                  final totals =
                      (data['totals'] as Map?)?.cast<String, dynamic>() ??
                      const {};
                  return GridView.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: 1.28,
                    children: [
                      _KpiCard(
                        title: 'Delivered Revenue',
                        value: 'PHP ${totals['delivered_revenue'] ?? 0}',
                        icon: Icons.account_balance_wallet_outlined,
                      ),
                      _KpiCard(
                        title: 'Total Orders',
                        value: '${totals['orders'] ?? 0}',
                        icon: Icons.shopping_bag_outlined,
                      ),
                      _KpiCard(
                        title: 'Pending Orders',
                        value: '${totals['pending_orders'] ?? 0}',
                        icon: Icons.pending_actions_outlined,
                      ),
                      _KpiCard(
                        title: 'Custom Bouquet',
                        value: '${totals['custom_bouquet_orders'] ?? 0}',
                        icon: Icons.local_florist_outlined,
                      ),
                    ],
                  );
                },
                loading: () => const _LoaderCard(),
                error: (e, _) => AdminErrorCard(extractApiError(e)),
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.assessment_outlined),
                  title: const Text('Financial reports and trends'),
                  subtitle: const Text(
                    'Open revenue analytics, period reports, and conversion insights.',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/admin/reports'),
                ),
              ),
            ],
            if (_focus == 'support') ...[
              const AdminSectionTitle('Customer & Seller Support'),
              asyncOverview.when(
                data: (data) {
                  final totals =
                      (data['totals'] as Map?)?.cast<String, dynamic>() ??
                      const {};
                  final seller = (data['seller'] as Map?)
                      ?.cast<String, dynamic>();
                  return Column(
                    children: [
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.people_outline),
                          title: Text('Users: ${totals['users'] ?? 0}'),
                          subtitle: const Text(
                            'Monitor active user base and escalate urgent customer issues.',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.go('/admin/customers'),
                        ),
                      ),
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.storefront_outlined),
                          title: Text(
                            seller == null
                                ? 'Seller profile not set'
                                : 'Seller: ${seller['first_name'] ?? ''} ${seller['last_name'] ?? ''}',
                          ),
                          subtitle: Text(
                            seller == null
                                ? 'Create or verify the primary seller account.'
                                : '${seller['email'] ?? ''}',
                          ),
                        ),
                      ),
                      const Card(
                        child: ExpansionTile(
                          title: Text('Support escalation checklist'),
                          subtitle: Text(
                            'Use this flow for complaints and disputes.',
                          ),
                          childrenPadding: EdgeInsets.fromLTRB(12, 0, 12, 12),
                          children: [
                            _ChecklistItem('Review customer ticket details'),
                            _ChecklistItem('Collect order/payment evidence'),
                            _ChecklistItem('Ask seller response within SLA'),
                            _ChecklistItem(
                              'Issue decision and notify both parties',
                            ),
                            _ChecklistItem('Log resolution for audit history'),
                          ],
                        ),
                      ),
                    ],
                  );
                },
                loading: () => const _LoaderCard(),
                error: (e, _) => AdminErrorCard(extractApiError(e)),
              ),
            ],
            if (_focus == 'security') ...[
              const AdminSectionTitle('Platform Health & Security'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: const [
                      _HealthPill(label: 'App', ok: true),
                      _HealthPill(label: 'API', ok: true),
                      _HealthPill(label: 'Payments', ok: true),
                      _HealthPill(label: 'Email', ok: true),
                      _HealthPill(label: 'Database', ok: true),
                      _HealthPill(label: 'Backups', ok: true),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Card(
                child: ExpansionTile(
                  title: Text('Daily admin security checklist'),
                  subtitle: Text('Morning, ongoing, and evening essentials'),
                  childrenPadding: EdgeInsets.fromLTRB(12, 0, 12, 12),
                  children: [
                    _ChecklistItem('Check system health and error spikes'),
                    _ChecklistItem('Review payment failures and COD mismatch'),
                    _ChecklistItem('Verify low-stock and oversell risk'),
                    _ChecklistItem('Review suspicious access attempts'),
                    _ChecklistItem('Confirm backup completion and status'),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            const AdminSectionTitle('Recent Orders'),
            asyncOverview.when(
              data: (data) {
                final recentOrders =
                    (data['recent_orders'] as List<dynamic>? ?? const [])
                        .whereType<Map>()
                        .map((e) => Map<String, dynamic>.from(e))
                        .toList();
                if (recentOrders.isEmpty) {
                  return const AdminEmptyStateCard(
                    title: 'No recent orders',
                    subtitle: 'New orders will appear here as they come in.',
                    icon: Icons.receipt_long_outlined,
                  );
                }
                return Column(
                  children: recentOrders.take(5).map((o) {
                    final status = (o['status'] ?? 'pending').toString();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          title: Text(
                            (o['order_number'] ?? 'Order').toString(),
                          ),
                          subtitle: Text(
                            '${o['first_name'] ?? ''} ${o['last_name'] ?? ''}\nPHP ${o['total_amount'] ?? 0}',
                          ),
                          trailing: _StatusChip(status: status),
                          isThreeLine: true,
                          onTap: () {
                            ref
                                .read(adminOrdersStatusFilterProvider.notifier)
                                .state = status
                                .toLowerCase();
                            context.go('/admin/orders');
                          },
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
              loading: () => const _LoaderCard(),
              error: (e, _) => AdminErrorCard(extractApiError(e)),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoaderCard extends StatelessWidget {
  const _LoaderCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18),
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
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label),
    );
  }
}

class _AlertTile extends StatelessWidget {
  const _AlertTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          leading: Icon(icon, color: Colors.orange.shade700),
          title: Text(title),
          subtitle: Text(subtitle),
          trailing: TextButton(onPressed: onTap, child: Text(actionLabel)),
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

class _HealthPill extends StatelessWidget {
  const _HealthPill({required this.label, required this.ok});

  final String label;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    final color = ok ? Colors.green : Colors.red;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            ok ? Icons.check_circle_outline : Icons.error_outline,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 5),
          Text(
            '$label ${ok ? 'OK' : 'Issue'}',
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _ChecklistItem extends StatelessWidget {
  const _ChecklistItem(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(Icons.check_circle_outline, size: 16),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
