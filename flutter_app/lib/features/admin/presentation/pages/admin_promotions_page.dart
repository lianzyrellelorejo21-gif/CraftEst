import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/api_service.dart';
import '../widgets/admin_ui.dart';

final adminPromotionsProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get<Map<String, dynamic>>('/admin/promotions');
  final list = (res.data?['data'] as List<dynamic>? ?? const []);
  return list
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();
});

class AdminPromotionsPage extends ConsumerStatefulWidget {
  const AdminPromotionsPage({super.key});

  @override
  ConsumerState<AdminPromotionsPage> createState() =>
      _AdminPromotionsPageState();
}

class _AdminPromotionsPageState extends ConsumerState<AdminPromotionsPage> {
  bool _busy = false;

  String _err(Object e) {
    if (e is DioException) {
      final d = e.response?.data;
      if (d is Map && d['error'] is String) return d['error'] as String;
      return e.message ?? 'Request failed';
    }
    return 'Something went wrong';
  }

  Future<void> _refresh() async {
    ref.invalidate(adminPromotionsProvider);
    await ref.read(adminPromotionsProvider.future);
  }

  Future<void> _openDialog({Map<String, dynamic>? existing}) async {
    final codeCtrl = TextEditingController(
      text: (existing?['code'] ?? '').toString(),
    );
    final nameCtrl = TextEditingController(
      text: (existing?['name'] ?? '').toString(),
    );
    final valueCtrl = TextEditingController(
      text: (existing?['discount_value'] ?? '').toString(),
    );
    final minPurchaseCtrl = TextEditingController(
      text: (existing?['min_purchase'] ?? '').toString(),
    );
    final usageLimitCtrl = TextEditingController(
      text: (existing?['usage_limit'] ?? '').toString(),
    );
    var discountType = (existing?['discount_type'] ?? 'percentage').toString();
    var applyTo = (existing?['apply_to'] ?? 'all').toString();
    var isActive = existing == null ? true : existing['is_active'] == true;

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Create Promotion' : 'Edit Promotion'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: codeCtrl,
                  decoration: const InputDecoration(labelText: 'Code'),
                ),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Name'),
                ),
                TextField(
                  controller: valueCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Discount Value',
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: discountType,
                  items: const [
                    DropdownMenuItem(
                      value: 'percentage',
                      child: Text('Percentage'),
                    ),
                    DropdownMenuItem(value: 'fixed', child: Text('Fixed')),
                  ],
                  onChanged: (v) =>
                      setDialogState(() => discountType = v ?? 'percentage'),
                  decoration: const InputDecoration(labelText: 'Discount Type'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: applyTo,
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All')),
                    DropdownMenuItem(
                      value: 'products',
                      child: Text('Products'),
                    ),
                    DropdownMenuItem(
                      value: 'custom_orders',
                      child: Text('Custom Orders'),
                    ),
                  ],
                  onChanged: (v) => setDialogState(() => applyTo = v ?? 'all'),
                  decoration: const InputDecoration(labelText: 'Apply To'),
                ),
                TextField(
                  controller: minPurchaseCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Min Purchase (optional)',
                  ),
                ),
                TextField(
                  controller: usageLimitCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Usage Limit (optional)',
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active'),
                  value: isActive,
                  onChanged: (v) => setDialogState(() => isActive = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(existing == null ? 'Create' : 'Save'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;

    final discountValue = double.tryParse(valueCtrl.text.trim());
    if (codeCtrl.text.trim().isEmpty ||
        nameCtrl.text.trim().isEmpty ||
        discountValue == null ||
        discountValue <= 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Code, name, and positive discount value are required'),
        ),
      );
      return;
    }

    final payload = <String, dynamic>{
      'code': codeCtrl.text.trim().toUpperCase(),
      'name': nameCtrl.text.trim(),
      'discount_type': discountType,
      'discount_value': discountValue,
      'apply_to': applyTo,
      'is_active': isActive,
    };
    final minPurchase = double.tryParse(minPurchaseCtrl.text.trim());
    final usageLimit = int.tryParse(usageLimitCtrl.text.trim());
    if (minPurchase != null) payload['min_purchase'] = minPurchase;
    if (usageLimit != null) payload['usage_limit'] = usageLimit;

    if (_busy) return;
    setState(() => _busy = true);
    try {
      final dio = ref.read(dioProvider);
      if (existing == null) {
        await dio.post('/admin/promotions', data: payload);
      } else {
        await dio.patch('/admin/promotions/${existing['id']}', data: payload);
      }
      await _refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existing == null ? 'Promotion created' : 'Promotion updated',
          ),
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

  Future<void> _deletePromo(String id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Promotion'),
        content: const Text('Are you sure you want to delete this promotion?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    if (_busy) return;
    setState(() => _busy = true);
    try {
      final dio = ref.read(dioProvider);
      await dio.delete('/admin/promotions/$id');
      await _refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Promotion deleted')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_err(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleActive(Map<String, dynamic> promo) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final dio = ref.read(dioProvider);
      await dio.patch(
        '/admin/promotions/${promo['id']}',
        data: {'is_active': !(promo['is_active'] == true)},
      );
      await _refresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_err(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncPromos = ref.watch(adminPromotionsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Promotions'),
        actions: [
          IconButton(
            onPressed: _busy ? null : () => _openDialog(),
            icon: const Icon(Icons.add),
            tooltip: 'Create promotion',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: asyncPromos.when(
          data: (rows) {
            final content = rows.map((p) {
              final active = p['is_active'] == true;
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
                              '${p['code']} | ${p['name']}',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          Switch(
                            value: active,
                            onChanged: _busy ? null : (_) => _toggleActive(p),
                          ),
                        ],
                      ),
                      Text(
                        '${p['discount_type']} ${p['discount_value']} | apply_to: ${p['apply_to']}',
                      ),
                      Text(
                        'Used: ${p['used_count'] ?? 0}/${p['usage_limit'] ?? 'infinity'} | Min: ${p['min_purchase'] ?? 0}',
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton(
                            onPressed: _busy
                                ? null
                                : () => _openDialog(existing: p),
                            child: const Text('Edit'),
                          ),
                          OutlinedButton(
                            onPressed: _busy
                                ? null
                                : () => _deletePromo(p['id'].toString()),
                            child: const Text('Delete'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }).toList();
            if (rows.isEmpty) {
              return ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  const AdminPageHeader(
                    title: 'Promotions',
                    subtitle: 'Create and manage promo campaigns for CraftEst.',
                    icon: Icons.local_offer_outlined,
                  ),
                  const SizedBox(height: 40),
                  const AdminEmptyStateCard(
                    title: 'No promotions yet',
                    subtitle: 'Create your first campaign to boost conversion.',
                    icon: Icons.local_offer_outlined,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _busy ? null : () => _openDialog(),
                    icon: const Icon(Icons.add),
                    label: const Text('Create Promotion'),
                  ),
                ],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: content.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                if (i == 0) {
                  return const AdminPageHeader(
                    title: 'Promotions',
                    subtitle: 'Create and manage promo campaigns for CraftEst.',
                    icon: Icons.local_offer_outlined,
                  );
                }
                return content[i - 1];
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Padding(
            padding: const EdgeInsets.all(12),
            child: AdminErrorCard(_err(e)),
          ),
        ),
      ),
    );
  }
}
