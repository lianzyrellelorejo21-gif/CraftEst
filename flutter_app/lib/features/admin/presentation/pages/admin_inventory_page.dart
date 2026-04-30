import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/services/api_service.dart';
import '../widgets/admin_ui.dart';

final adminInventoryProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get<Map<String, dynamic>>(
    '/admin/inventory',
    queryParameters: {'limit': 200},
  );
  final list = (res.data?['data'] as List<dynamic>? ?? const []);
  return list
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();
});

final adminInventoryHistoryProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
      final dio = ref.watch(dioProvider);
      final res = await dio.get<Map<String, dynamic>>(
        '/admin/inventory/history',
        queryParameters: {'limit': 50},
      );
      final list = (res.data?['data'] as List<dynamic>? ?? const []);
      return list
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    });

class AdminInventoryPage extends ConsumerStatefulWidget {
  const AdminInventoryPage({super.key});

  @override
  ConsumerState<AdminInventoryPage> createState() => _AdminInventoryPageState();
}

class _AdminInventoryPageState extends ConsumerState<AdminInventoryPage> {
  bool _busy = false;

  int _toInt(Object? value) => int.tryParse('${value ?? 0}') ?? 0;

  String _riskLevel(Map<String, dynamic> product) {
    final available = _toInt(product['available']);
    if (available <= 3) return 'critical';
    if (available <= 10) return 'low';
    return 'healthy';
  }

  Color _riskColor(String risk) {
    switch (risk) {
      case 'critical':
        return Colors.red;
      case 'low':
        return Colors.orange;
      default:
        return Colors.green;
    }
  }

  String _riskLabel(String risk) {
    switch (risk) {
      case 'critical':
        return 'Critical';
      case 'low':
        return 'Low';
      default:
        return 'Healthy';
    }
  }

  String _error(Object e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['error'] is String)
        return data['error'] as String;
      return e.message ?? 'Request failed';
    }
    return 'Something went wrong';
  }

  Future<void> _adjustStock(Map<String, dynamic> product) async {
    final deltaCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Adjust ${product['name']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: deltaCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: false,
                signed: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Quantity delta',
                hintText: 'Use +10 or -3',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(labelText: 'Reason'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final delta = int.tryParse(deltaCtrl.text.trim());
    if (delta == null || delta == 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a non-zero integer delta')),
      );
      return;
    }
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final dio = ref.read(dioProvider);
      await dio.patch(
        '/admin/inventory/${product['id']}',
        data: {
          'quantity_delta': delta,
          if (reasonCtrl.text.trim().isNotEmpty)
            'reason': reasonCtrl.text.trim(),
        },
      );
      ref.invalidate(adminInventoryProvider);
      ref.invalidate(adminInventoryHistoryProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Stock updated')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_error(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _quickRestock(Map<String, dynamic> product, int delta) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final dio = ref.read(dioProvider);
      await dio.patch(
        '/admin/inventory/${product['id']}',
        data: {'quantity_delta': delta, 'reason': 'Quick restock +$delta'},
      );
      ref.invalidate(adminInventoryProvider);
      ref.invalidate(adminInventoryHistoryProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${product['name']} restocked by +$delta')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_error(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncInventory = ref.watch(adminInventoryProvider);
    final asyncHistory = ref.watch(adminInventoryHistoryProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventory Management'),
        actions: [
          IconButton(
            tooltip: 'Analytics',
            onPressed: () => context.go('/admin/analytics'),
            icon: const Icon(Icons.query_stats_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(adminInventoryProvider);
          ref.invalidate(adminInventoryHistoryProvider);
          await Future.wait([
            ref.read(adminInventoryProvider.future),
            ref.read(adminInventoryHistoryProvider.future),
          ]);
        },
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            const AdminPageHeader(
              title: 'Inventory',
              subtitle: 'Track stock, reservations, and adjustment history.',
              icon: Icons.inventory_2_outlined,
            ),
            const SizedBox(height: 10),
            const AdminSectionTitle('Current Stock'),
            const SizedBox(height: 8),
            asyncInventory.when(
              data: (items) {
                if (items.isEmpty) {
                  return const AdminEmptyStateCard(
                    title: 'No active products',
                    subtitle:
                        'Add or activate products to start inventory tracking.',
                    icon: Icons.inventory_2_outlined,
                  );
                }
                final sorted = [...items]
                  ..sort((a, b) {
                    final ar = _riskLevel(a);
                    final br = _riskLevel(b);
                    final rank = {'critical': 0, 'low': 1, 'healthy': 2};
                    final compareRisk = (rank[ar] ?? 99).compareTo(
                      rank[br] ?? 99,
                    );
                    if (compareRisk != 0) return compareRisk;
                    return _toInt(
                      a['available'],
                    ).compareTo(_toInt(b['available']));
                  });
                final criticalCount = sorted
                    .where((p) => _riskLevel(p) == 'critical')
                    .length;
                final lowCount = sorted
                    .where((p) => _riskLevel(p) == 'low')
                    .length;
                final healthyCount = sorted
                    .where((p) => _riskLevel(p) == 'healthy')
                    .length;
                final lowStock = sorted
                    .where((p) => _riskLevel(p) != 'healthy')
                    .take(5)
                    .toList();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Expanded(
                              child: _StatPill(
                                label: 'Critical',
                                value: '$criticalCount',
                                color: Colors.red,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _StatPill(
                                label: 'Low',
                                value: '$lowCount',
                                color: Colors.orange,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _StatPill(
                                label: 'Healthy',
                                value: '$healthyCount',
                                color: Colors.green,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Priority Restock',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 8),
                            if (lowStock.isEmpty)
                              const Text(
                                'Great job. No low-stock items right now.',
                              )
                            else
                              ...lowStock.map((p) {
                                final available = _toInt(p['available']);
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${p['name']} (Available: $available)',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: _busy
                                            ? null
                                            : () => _quickRestock(p, 10),
                                        child: const Text('+10'),
                                      ),
                                      TextButton(
                                        onPressed: _busy
                                            ? null
                                            : () => _quickRestock(p, 20),
                                        child: const Text('+20'),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...sorted.map((p) {
                      final risk = _riskLevel(p);
                      final riskColor = _riskColor(risk);
                      return Card(
                        child: ListTile(
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  (p['name'] ?? 'Product').toString(),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: riskColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  _riskLabel(risk),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: riskColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          subtitle: Text(
                            'Stock: ${p['stock_quantity'] ?? 0}  |  Reserved: ${p['reserved_stock'] ?? 0}  |  Available: ${p['available'] ?? 0}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () => _quickRestock(p, 10),
                                child: const Text('+10'),
                              ),
                              OutlinedButton(
                                onPressed: _busy ? null : () => _adjustStock(p),
                                child: const Text('Adjust'),
                              ),
                            ],
                          ),
                          leading: Icon(
                            risk == 'healthy'
                                ? Icons.inventory_2_outlined
                                : Icons.warning_amber_rounded,
                            color: riskColor,
                          ),
                          titleAlignment: ListTileTitleAlignment.center,
                          dense: false,
                        ),
                      );
                    }),
                  ],
                );
              },
              loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Card(
                child: ListTile(
                  title: const Text('Failed to load inventory'),
                  subtitle: Text(_error(e)),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const AdminSectionTitle('Recent Stock Adjustments'),
            const SizedBox(height: 8),
            asyncHistory.when(
              data: (rows) {
                if (rows.isEmpty) {
                  return const AdminEmptyStateCard(
                    title: 'No inventory transactions yet',
                    subtitle: 'Stock adjustments will appear here.',
                    icon: Icons.history_outlined,
                  );
                }
                return Column(
                  children: rows.map((r) {
                    final delta =
                        int.tryParse((r['quantity_delta'] ?? '0').toString()) ??
                        0;
                    final deltaLabel = delta > 0 ? '+$delta' : '$delta';
                    return Card(
                      child: ListTile(
                        title: Text(
                          (r['product_name'] ?? 'Product').toString(),
                        ),
                        subtitle: Text(
                          '${r['reason'] ?? 'No reason'}\nBy: ${(r['created_by_email'] ?? 'system').toString()}',
                        ),
                        isThreeLine: true,
                        trailing: Text(
                          deltaLabel,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: delta >= 0 ? Colors.green : Colors.red,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
              loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Card(
                child: ListTile(
                  title: const Text('Failed to load inventory history'),
                  subtitle: Text(_error(e)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final bg = color.withValues(alpha: 0.12);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: color,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}
