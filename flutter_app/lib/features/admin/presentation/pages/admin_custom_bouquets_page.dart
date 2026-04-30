import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/api_service.dart';
import '../widgets/admin_ui.dart';

final bouquetStatusFilterProvider = StateProvider<String?>((ref) => null);

final adminCustomBouquetsProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final dio = ref.watch(dioProvider);
  final status = ref.watch(bouquetStatusFilterProvider);
  final qp = <String, dynamic>{'limit': 50};
  if (status != null && status.isNotEmpty) qp['status'] = status;
  final res = await dio.get<Map<String, dynamic>>(
    '/seller/custom-bouquets',
    queryParameters: qp,
  );
  final list = (res.data?['data'] as List<dynamic>? ?? const []);
  return list
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();
});

class AdminCustomBouquetsPage extends ConsumerStatefulWidget {
  const AdminCustomBouquetsPage({super.key});

  @override
  ConsumerState<AdminCustomBouquetsPage> createState() =>
      _AdminCustomBouquetsPageState();
}

class _AdminCustomBouquetsPageState
    extends ConsumerState<AdminCustomBouquetsPage> {
  bool _busy = false;

  static const _filters = <String?>[
    null,
    'pending',
    'acknowledged',
    'in_progress',
    'quality_check',
    'approved',
    'ready_for_delivery',
    'out_for_delivery',
    'delivered',
  ];

  String _err(Object e) {
    if (e is DioException) {
      final d = e.response?.data;
      if (d is Map && d['error'] is String) return d['error'] as String;
      return e.message ?? 'Request failed';
    }
    return 'Something went wrong';
  }

  Future<void> _changeStatus(String id, String status) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final dio = ref.read(dioProvider);
      await dio.patch(
        '/seller/custom-bouquets/$id/status',
        data: {'status': status},
      );
      ref.invalidate(adminCustomBouquetsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Moved to $status')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_err(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _uploadQualityPhoto(String id) async {
    final photoCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Upload Quality Photo'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: photoCtrl,
              decoration: const InputDecoration(
                labelText: 'Photo URL',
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
            child: const Text('Submit'),
          ),
        ],
      ),
    );
    if (ok != true || photoCtrl.text.trim().isEmpty) return;
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final dio = ref.read(dioProvider);
      await dio.post(
        '/seller/custom-bouquets/$id/quality-photo',
        data: {
          'photo_url': photoCtrl.text.trim(),
          if (noteCtrl.text.trim().isNotEmpty) 'notes': noteCtrl.text.trim(),
        },
      );
      ref.invalidate(adminCustomBouquetsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Quality photo uploaded')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_err(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _approval(String id, bool approved) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final dio = ref.read(dioProvider);
      await dio.post(
        '/seller/custom-bouquets/$id/customer-approval',
        data: {
          'approved': approved,
          'note': approved ? 'Approved by customer' : 'Needs revision',
        },
      );
      ref.invalidate(adminCustomBouquetsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(approved ? 'Marked approved' : 'Marked for revision'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_err(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openDetails(String id) async {
    try {
      final dio = ref.read(dioProvider);
      final res = await dio.get<Map<String, dynamic>>(
        '/seller/custom-bouquets/$id',
      );
      final data = res.data ?? const <String, dynamic>{};
      final items = (data['items'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (context) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bouquet Details',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text('Design: ${(data['design_name'] ?? '-').toString()}'),
                  Text(
                    'Style: ${(data['arrangement_style'] ?? '-').toString()}',
                  ),
                  Text(
                    'Instructions: ${(data['special_instructions'] ?? 'No special instructions').toString()}',
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Flower Composition',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  if (items.isEmpty)
                    const Text('No flower items recorded.')
                  else
                    ...items.map(
                      (i) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text((i['flower_name'] ?? 'Flower').toString()),
                        subtitle: Text(
                          'Qty: ${i['quantity'] ?? 0}  Color: ${(i['color_variant'] ?? '-').toString()}',
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_err(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = ref.watch(bouquetStatusFilterProvider);
    final asyncRows = ref.watch(adminCustomBouquetsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Custom Bouquet Queue')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(adminCustomBouquetsProvider);
          await ref.read(adminCustomBouquetsProvider.future);
        },
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 12, 12, 2),
              child: AdminPageHeader(
                title: 'Custom Bouquet Queue',
                subtitle:
                    'Manage creation, quality check, and approval stages.',
                icon: Icons.local_florist_outlined,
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
                itemCount: _filters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final f = _filters[i];
                  final label = f == null ? 'All' : f.replaceAll('_', ' ');
                  return ChoiceChip(
                    label: Text(label),
                    selected: selected == f,
                    onSelected: (_) {
                      ref.read(bouquetStatusFilterProvider.notifier).state = f;
                    },
                  );
                },
              ),
            ),
            Expanded(
              child: asyncRows.when(
                data: (rows) {
                  if (rows.isEmpty) {
                    return const Center(
                      child: Text('No custom bouquets found'),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: rows.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final row = rows[i];
                      final id = row['id'].toString();
                      final status = (row['status'] ?? 'pending').toString();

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
                                      (row['design_name'] ?? 'Custom Bouquet')
                                          .toString(),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                  _QueueStatusBadge(status: status),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Order: ${(row['order_number'] ?? '-').toString()}',
                              ),
                              Text(
                                'Customer: ${(row['first_name'] ?? '').toString()} ${(row['last_name'] ?? '').toString()}',
                              ),
                              Text('Stems: ${row['total_stems'] ?? 0}'),
                              Text('Total: PHP ${row['total_price'] ?? 0}'),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  OutlinedButton(
                                    onPressed: () => _openDetails(id),
                                    child: const Text('Details'),
                                  ),
                                  if (status == 'pending')
                                    FilledButton(
                                      onPressed: _busy
                                          ? null
                                          : () => _changeStatus(
                                              id,
                                              'acknowledged',
                                            ),
                                      child: const Text('Acknowledge'),
                                    ),
                                  if (status == 'acknowledged')
                                    FilledButton(
                                      onPressed: _busy
                                          ? null
                                          : () => _changeStatus(
                                              id,
                                              'in_progress',
                                            ),
                                      child: const Text('Start Work'),
                                    ),
                                  if (status == 'in_progress' ||
                                      status == 'quality_check')
                                    OutlinedButton(
                                      onPressed: _busy
                                          ? null
                                          : () => _uploadQualityPhoto(id),
                                      child: const Text('Quality Photo'),
                                    ),
                                  if (status == 'quality_check')
                                    FilledButton(
                                      onPressed: _busy
                                          ? null
                                          : () => _approval(id, true),
                                      child: const Text('Customer Approved'),
                                    ),
                                  if (status == 'quality_check')
                                    OutlinedButton(
                                      onPressed: _busy
                                          ? null
                                          : () => _approval(id, false),
                                      child: const Text('Needs Revision'),
                                    ),
                                  if (status == 'approved')
                                    FilledButton(
                                      onPressed: _busy
                                          ? null
                                          : () => _changeStatus(
                                              id,
                                              'ready_for_delivery',
                                            ),
                                      child: const Text('Ready for Delivery'),
                                    ),
                                  if (status == 'ready_for_delivery')
                                    FilledButton(
                                      onPressed: _busy
                                          ? null
                                          : () => _changeStatus(
                                              id,
                                              'out_for_delivery',
                                            ),
                                      child: const Text('Dispatch'),
                                    ),
                                  if (status == 'out_for_delivery')
                                    FilledButton(
                                      onPressed: _busy
                                          ? null
                                          : () =>
                                                _changeStatus(id, 'delivered'),
                                      child: const Text('Mark Delivered'),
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
                error: (e, _) => Center(child: Text(_err(e))),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QueueStatusBadge extends StatelessWidget {
  const _QueueStatusBadge({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final normalized = status.toLowerCase();
    final color = switch (normalized) {
      'delivered' => Colors.green,
      'cancelled' => Colors.red,
      'failed' => Colors.red,
      'out_for_delivery' => Colors.blue,
      'ready_for_delivery' => Colors.teal,
      'quality_check' => Colors.purple,
      'approved' => Colors.green,
      'in_progress' => Colors.orange,
      'acknowledged' => Colors.indigo,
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
