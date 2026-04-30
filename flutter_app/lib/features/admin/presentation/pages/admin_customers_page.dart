import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/api_service.dart';
import '../widgets/admin_ui.dart';

final customerSearchProvider = StateProvider<String>((ref) => '');

final adminCustomersProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final dio = ref.watch(dioProvider);
  final search = ref.watch(customerSearchProvider).trim();
  final res = await dio.get<Map<String, dynamic>>(
    '/admin/customers',
    queryParameters: {'limit': 100, if (search.isNotEmpty) 'search': search},
  );
  final list = (res.data?['data'] as List<dynamic>? ?? const []);
  return list
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();
});

class AdminCustomersPage extends ConsumerStatefulWidget {
  const AdminCustomersPage({super.key});

  @override
  ConsumerState<AdminCustomersPage> createState() => _AdminCustomersPageState();
}

class _AdminCustomersPageState extends ConsumerState<AdminCustomersPage> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _err(Object e) {
    if (e is DioException) {
      final d = e.response?.data;
      if (d is Map && d['error'] is String) return d['error'] as String;
      return e.message ?? 'Request failed';
    }
    return 'Something went wrong';
  }

  Future<void> _openCustomerDetails(Map<String, dynamic> customer) async {
    final dio = ref.read(dioProvider);
    try {
      final profileRes = await dio.get<Map<String, dynamic>>(
        '/admin/customers/${customer['id']}',
      );
      final orderRes = await dio.get<Map<String, dynamic>>(
        '/admin/customers/${customer['id']}/orders',
        queryParameters: {'limit': 20},
      );
      final profile = profileRes.data ?? <String, dynamic>{};
      final addresses = (profile['addresses'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      final orders = (orderRes.data?['data'] as List<dynamic>? ?? const [])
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
                    'Customer Profile',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${profile['first_name'] ?? ''} ${profile['last_name'] ?? ''}',
                  ),
                  Text((profile['email'] ?? '-').toString()),
                  Text((profile['phone_number'] ?? '-').toString()),
                  const SizedBox(height: 8),
                  Text('Total Orders: ${profile['total_orders'] ?? 0}'),
                  Text('Total Spent: PHP ${profile['total_spent'] ?? 0}'),
                  const SizedBox(height: 12),
                  Text(
                    'Addresses',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  if (addresses.isEmpty)
                    const Text('No addresses')
                  else
                    ...addresses.map(
                      (a) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text((a['label'] ?? 'Address').toString()),
                        subtitle: Text(
                          '${a['street_address'] ?? ''}, ${a['city'] ?? ''}',
                        ),
                        trailing: a['is_default'] == true
                            ? const Chip(label: Text('Default'))
                            : null,
                      ),
                    ),
                  const SizedBox(height: 12),
                  Text(
                    'Recent Orders',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  if (orders.isEmpty)
                    const Text('No orders yet')
                  else
                    ...orders.map(
                      (o) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text((o['order_number'] ?? 'Order').toString()),
                        subtitle: Text(
                          'PHP ${o['total_amount'] ?? 0} | ${(o['status'] ?? '-').toString()}',
                        ),
                        trailing: Text((o['payment_status'] ?? '-').toString()),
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
    final asyncCustomers = ref.watch(adminCustomersProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Customers')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(adminCustomersProvider);
          await ref.read(adminCustomersProvider.future);
        },
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 12, 12, 2),
              child: AdminPageHeader(
                title: 'Customers',
                subtitle:
                    'Search and review customer profiles and order history.',
                icon: Icons.people_outline,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _searchCtrl,
                decoration: const InputDecoration(
                  hintText: 'Search customer by name or email',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (v) =>
                    ref.read(customerSearchProvider.notifier).state = v,
              ),
            ),
            Expanded(
              child: asyncCustomers.when(
                data: (customers) {
                  if (customers.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(12),
                      child: AdminEmptyStateCard(
                        title: 'No customers found',
                        subtitle:
                            'Try a different search term or clear the search input.',
                        icon: Icons.people_outline,
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    itemCount: customers.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final c = customers[i];
                      return Card(
                        child: ListTile(
                          title: Text(
                            '${c['first_name'] ?? ''} ${c['last_name'] ?? ''}',
                          ),
                          subtitle: Text(
                            '${c['email'] ?? ''}\nOrders: ${c['total_orders'] ?? 0}  |  Spent: PHP ${c['total_spent'] ?? 0}',
                          ),
                          isThreeLine: true,
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _openCustomerDetails(c),
                        ),
                      );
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
          ],
        ),
      ),
    );
  }
}
