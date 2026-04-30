import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/api_service.dart';
import '../widgets/admin_ui.dart';

final adminOrdersStatusFilterProvider = StateProvider<String?>((ref) => null);

final adminOrdersProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final dio = ref.watch(dioProvider);
  final status = ref.watch(adminOrdersStatusFilterProvider);
  final query = <String, dynamic>{'limit': 100};
  if (status != null && status.isNotEmpty) {
    query['status'] = status;
  }
  final res = await dio.get<Map<String, dynamic>>(
    '/admin/orders',
    queryParameters: query,
  );
  final list = (res.data?['data'] as List<dynamic>? ?? const []);
  return list
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();
});

final adminDeliveriesProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get<Map<String, dynamic>>('/admin/deliveries');
  final list = (res.data?['data'] as List<dynamic>? ?? const []);
  return list
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();
});

final adminDeliveryAssignmentsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
      final dio = ref.watch(dioProvider);
      final res = await dio.get<Map<String, dynamic>>(
        '/admin/delivery-assignments',
      );
      final list = (res.data?['data'] as List<dynamic>? ?? const []);
      return list
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    });

class AdminOrdersPage extends ConsumerStatefulWidget {
  const AdminOrdersPage({super.key});

  @override
  ConsumerState<AdminOrdersPage> createState() => _AdminOrdersPageState();
}

class _AdminOrdersPageState extends ConsumerState<AdminOrdersPage> {
  bool _busy = false;

  static const _filters = <String?>[
    null,
    'pending',
    'processing',
    'ready',
    'out_for_delivery',
    'delivered',
    'cancelled',
    'failed',
  ];

  String? _nextStatus(String current) {
    return switch (current) {
      'pending' => 'processing',
      'processing' => 'ready',
      'ready' => 'out_for_delivery',
      'out_for_delivery' => 'delivered',
      'delivered' => 'completed',
      _ => null,
    };
  }

  Future<void> _setStatus({
    required String orderId,
    required String nextStatus,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final dio = ref.read(dioProvider);
      await dio.patch('/orders/$orderId', data: {'status': nextStatus});
      ref.invalidate(adminOrdersProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Order moved to $nextStatus')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_errorText(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmCod({
    required String orderId,
    String? deliveryPersonnelId,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final dio = ref.read(dioProvider);
      await dio.post(
        '/payments/$orderId/confirm',
        data: {
          'notes': 'Collected by admin',
          if (deliveryPersonnelId?.isNotEmpty ?? false)
            'delivery_personnel_id': deliveryPersonnelId,
        },
      );
      ref.invalidate(adminOrdersProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('COD confirmed')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_errorText(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _assignDelivery({
    required String orderId,
    required List<Map<String, dynamic>> riders,
  }) async {
    if (riders.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No delivery personnel available')),
      );
      return;
    }
    String? selectedId = riders.first['id']?.toString();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Assign Delivery'),
        content: StatefulBuilder(
          builder: (context, setDialogState) {
            return DropdownButtonFormField<String>(
              initialValue: selectedId,
              items: riders.map((r) {
                final id = r['id'].toString();
                final name = (r['name'] ?? 'Rider').toString();
                return DropdownMenuItem<String>(value: id, child: Text(name));
              }).toList(),
              onChanged: (v) => setDialogState(() => selectedId = v),
              decoration: const InputDecoration(
                labelText: 'Delivery personnel',
              ),
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Assign'),
          ),
        ],
      ),
    );

    if (ok != true || selectedId == null) return;
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final dio = ref.read(dioProvider);
      await dio.post(
        '/admin/orders/$orderId/assign-delivery',
        data: {'delivery_personnel_id': selectedId},
      );
      ref.invalidate(adminOrdersProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Delivery assigned')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_errorText(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _uploadProof(String orderId) async {
    final urlCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Upload Delivery Proof'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: urlCtrl,
              decoration: const InputDecoration(
                labelText: 'Proof image URL',
                hintText: 'https://...',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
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
            child: const Text('Upload'),
          ),
        ],
      ),
    );
    if (ok != true || urlCtrl.text.trim().isEmpty) return;
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final dio = ref.read(dioProvider);
      await dio.post(
        '/admin/orders/$orderId/delivery-proof',
        data: {
          'proof_image_url': urlCtrl.text.trim(),
          if (noteCtrl.text.trim().isNotEmpty) 'note': noteCtrl.text.trim(),
        },
      );
      ref.invalidate(adminDeliveryAssignmentsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Delivery proof uploaded')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_errorText(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addDeliveryPerson() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final vehicleCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Delivery Personnel'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: phoneCtrl,
              decoration: const InputDecoration(labelText: 'Phone'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: vehicleCtrl,
              decoration: const InputDecoration(labelText: 'Vehicle Type'),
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
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok != true || nameCtrl.text.trim().isEmpty) return;
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final dio = ref.read(dioProvider);
      await dio.post(
        '/admin/deliveries',
        data: {
          'name': nameCtrl.text.trim(),
          if (phoneCtrl.text.trim().isNotEmpty) 'phone': phoneCtrl.text.trim(),
          if (vehicleCtrl.text.trim().isNotEmpty)
            'vehicle_type': vehicleCtrl.text.trim(),
        },
      );
      ref.invalidate(adminDeliveriesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Delivery personnel added')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_errorText(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openDeliveryStaffModal(
    List<Map<String, dynamic>> riders,
  ) async {
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Text(
                    'Delivery Personnel',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () async {
                      Navigator.of(context).pop();
                      await _addDeliveryPerson();
                    },
                    icon: const Icon(Icons.person_add_alt_1),
                    label: const Text('Add'),
                  ),
                ],
              ),
              if (riders.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('No delivery personnel yet'),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: riders.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, i) {
                      final r = riders[i];
                      return Card(
                        child: ListTile(
                          title: Text((r['name'] ?? 'Rider').toString()),
                          subtitle: Text(
                            '${r['phone'] ?? '-'} | ${(r['vehicle_type'] ?? '-').toString()}',
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openDeliveryToolsModal({
    required String orderId,
    required String status,
    required String paymentStatus,
    required List<Map<String, dynamic>> riders,
    required Map<String, dynamic>? assignment,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Wrap(
            runSpacing: 8,
            children: [
              ListTile(
                leading: const Icon(Icons.local_shipping_outlined),
                title: const Text('Assign Delivery Personnel'),
                subtitle: const Text('Choose rider for this order'),
                onTap: () async {
                  Navigator.of(context).pop();
                  await _assignDelivery(orderId: orderId, riders: riders);
                },
              ),
              ListTile(
                leading: const Icon(Icons.add_photo_alternate_outlined),
                title: const Text('Upload Delivery Proof'),
                subtitle: const Text('Attach proof image URL'),
                onTap: () async {
                  Navigator.of(context).pop();
                  await _uploadProof(orderId);
                },
              ),
              if ((status == 'delivered' || status == 'completed') &&
                  paymentStatus != 'completed')
                ListTile(
                  leading: const Icon(Icons.payments_outlined),
                  title: const Text('Confirm COD'),
                  subtitle: const Text('Mark payment as collected'),
                  onTap: () async {
                    Navigator.of(context).pop();
                    await _confirmCod(
                      orderId: orderId,
                      deliveryPersonnelId: assignment?['delivery_personnel_id']
                          ?.toString(),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _errorText(Object e) {
    if (e is DioException) {
      final d = e.response?.data;
      if (d is Map && d['error'] is String) return d['error'] as String;
      return e.message ?? 'Request failed';
    }
    return 'Something went wrong';
  }

  @override
  Widget build(BuildContext context) {
    final selected = ref.watch(adminOrdersStatusFilterProvider);
    final asyncOrders = ref.watch(adminOrdersProvider);
    final asyncDeliveries = ref.watch(adminDeliveriesProvider);
    final asyncAssignments = ref.watch(adminDeliveryAssignmentsProvider);
    final deliveries = asyncDeliveries.valueOrNull ?? const [];
    final assignments =
        asyncAssignments.valueOrNull ?? const <Map<String, dynamic>>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Orders Board'),
        actions: [
          IconButton(
            tooltip: 'Delivery Staff',
            onPressed: () => _openDeliveryStaffModal(deliveries),
            icon: const Icon(Icons.person_add_alt_1),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(adminOrdersProvider);
          ref.invalidate(adminDeliveriesProvider);
          ref.invalidate(adminDeliveryAssignmentsProvider);
          await Future.wait([
            ref.read(adminOrdersProvider.future),
            ref.read(adminDeliveriesProvider.future),
            ref.read(adminDeliveryAssignmentsProvider.future),
          ]);
        },
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 12, 12, 2),
              child: AdminPageHeader(
                title: 'Orders',
                subtitle: 'Track order flow and assign deliveries.',
                icon: Icons.receipt_long_outlined,
              ),
            ),
            SizedBox(
              height: 50,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                scrollDirection: Axis.horizontal,
                itemBuilder: (context, i) {
                  final s = _filters[i];
                  final label = s == null ? 'All' : s.replaceAll('_', ' ');
                  final isSelected = selected == s;
                  return ChoiceChip(
                    label: Text(label),
                    selected: isSelected,
                    onSelected: (_) {
                      ref.read(adminOrdersStatusFilterProvider.notifier).state =
                          s;
                    },
                  );
                },
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemCount: _filters.length,
              ),
            ),
            Expanded(
              child: asyncOrders.when(
                data: (orders) {
                  if (orders.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(12),
                      child: AdminEmptyStateCard(
                        title: 'No orders in this status',
                        subtitle:
                            'Try another status filter or refresh to sync latest orders.',
                        icon: Icons.receipt_long_outlined,
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: orders.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final o = orders[index];
                      final orderId = o['id'].toString();
                      final status = (o['status'] ?? 'pending')
                          .toString()
                          .toLowerCase();
                      final paymentStatus = (o['payment_status'] ?? 'pending')
                          .toString();
                      final next = _nextStatus(status);
                      final isTerminal =
                          status == 'cancelled' || status == 'failed';
                      Map<String, dynamic>? assignment;
                      for (final a in assignments) {
                        if (a['order_id']?.toString() == orderId) {
                          assignment = a;
                          break;
                        }
                      }

                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      (o['order_number'] ?? 'Order').toString(),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                  _StatusBadge(status: status),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${o['first_name'] ?? ''} ${o['last_name'] ?? ''}',
                              ),
                              Text('Total: PHP ${o['total_amount'] ?? 0}'),
                              Text('Payment: $paymentStatus'),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  if (next != null && !isTerminal)
                                    FilledButton(
                                      onPressed: _busy
                                          ? null
                                          : () => _setStatus(
                                              orderId: orderId,
                                              nextStatus: next,
                                            ),
                                      child: Text(
                                        'Move to ${next.replaceAll('_', ' ')}',
                                      ),
                                    ),
                                  if (status == 'ready')
                                    OutlinedButton(
                                      onPressed: _busy
                                          ? null
                                          : () => _assignDelivery(
                                              orderId: orderId,
                                              riders: deliveries,
                                            ),
                                      child: const Text('Assign Delivery'),
                                    ),
                                  if (status == 'ready' ||
                                      status == 'out_for_delivery' ||
                                      status == 'delivered' ||
                                      status == 'completed')
                                    OutlinedButton(
                                      onPressed: _busy
                                          ? null
                                          : () => _openDeliveryToolsModal(
                                              orderId: orderId,
                                              status: status,
                                              paymentStatus: paymentStatus,
                                              riders: deliveries,
                                              assignment: assignment,
                                            ),
                                      child: const Text('Delivery Tools'),
                                    ),
                                  if ((status == 'delivered' ||
                                          status == 'completed') &&
                                      paymentStatus != 'completed')
                                    OutlinedButton(
                                      onPressed: _busy
                                          ? null
                                          : () => _confirmCod(
                                              orderId: orderId,
                                              deliveryPersonnelId:
                                                  assignment?['delivery_personnel_id']
                                                      ?.toString(),
                                            ),
                                      child: const Text('Confirm COD'),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.all(12),
                  child: AdminErrorCard(_errorText(e)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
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
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}
