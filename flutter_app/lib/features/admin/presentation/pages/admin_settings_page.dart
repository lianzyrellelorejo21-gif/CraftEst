import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/services/api_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../widgets/admin_ui.dart';

final adminAccessControlProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get<Map<String, dynamic>>(
    '/admin/settings/access-control',
  );
  return res.data ?? <String, dynamic>{};
});

class AdminSettingsPage extends ConsumerStatefulWidget {
  const AdminSettingsPage({super.key});

  @override
  ConsumerState<AdminSettingsPage> createState() => _AdminSettingsPageState();
}

class _AdminSettingsPageState extends ConsumerState<AdminSettingsPage> {
  final _shopName = TextEditingController();
  final _description = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _cod = TextEditingController();
  final _businessHours = TextEditingController();
  final _deliveryZones = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  String _section = 'platform';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _shopName.dispose();
    _description.dispose();
    _phone.dispose();
    _email.dispose();
    _cod.dispose();
    _businessHours.dispose();
    _deliveryZones.dispose();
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

  Future<void> _load() async {
    try {
      final dio = ref.read(dioProvider);
      final res = await dio.get<Map<String, dynamic>>('/admin/settings');
      final data = res.data ?? <String, dynamic>{};
      _shopName.text = (data['shop_name'] ?? '').toString();
      _description.text = (data['shop_description'] ?? '').toString();
      _phone.text = (data['contact_phone'] ?? '').toString();
      _email.text = (data['contact_email'] ?? '').toString();
      _cod.text = (data['cod_instructions'] ?? '').toString();
      _businessHours.text = const JsonEncoder.withIndent(
        '  ',
      ).convert(data['business_hours'] ?? {});
      _deliveryZones.text = const JsonEncoder.withIndent(
        '  ',
      ).convert(data['delivery_zones'] ?? []);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_err(e))));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final dio = ref.read(dioProvider);
      final parsedBusiness =
          jsonDecode(_businessHours.text) as Map<String, dynamic>;
      final parsedZones = jsonDecode(_deliveryZones.text) as List<dynamic>;

      await dio.patch(
        '/admin/settings',
        data: {
          'shop_name': _shopName.text.trim(),
          'shop_description': _description.text.trim().isEmpty
              ? null
              : _description.text.trim(),
          'contact_phone': _phone.text.trim().isEmpty
              ? null
              : _phone.text.trim(),
          'contact_email': _email.text.trim().isEmpty
              ? null
              : _email.text.trim(),
          'cod_instructions': _cod.text.trim().isEmpty
              ? null
              : _cod.text.trim(),
        },
      );
      await dio.patch(
        '/admin/settings/business-hours',
        data: {'business_hours': parsedBusiness},
      );
      await dio.patch(
        '/admin/settings/delivery-zones',
        data: {'delivery_zones': parsedZones},
      );

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Settings saved')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_err(e))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _actionCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  Widget _sectionChip({
    required String keyValue,
    required String label,
    required IconData icon,
  }) {
    final selected = _section == keyValue;
    return ChoiceChip(
      selected: selected,
      avatar: Icon(icon, size: 16),
      label: Text(label),
      onSelected: (_) => setState(() => _section = keyValue),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accessControl = ref.watch(adminAccessControlProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Settings'),
        actions: [
          IconButton(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save_outlined),
            tooltip: 'Save settings',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const AdminPageHeader(
                  title: 'Admin Settings',
                  subtitle:
                      'Configure platform operations, payment flow, delivery setup, and governance.',
                  icon: Icons.settings_suggest_outlined,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _sectionChip(
                      keyValue: 'platform',
                      label: 'Platform',
                      icon: Icons.storefront_outlined,
                    ),
                    _sectionChip(
                      keyValue: 'payments',
                      label: 'Payments',
                      icon: Icons.payments_outlined,
                    ),
                    _sectionChip(
                      keyValue: 'delivery',
                      label: 'Delivery',
                      icon: Icons.local_shipping_outlined,
                    ),
                    _sectionChip(
                      keyValue: 'security',
                      label: 'Security',
                      icon: Icons.shield_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const AdminSectionTitle('Access Control'),
                accessControl.when(
                  data: (data) {
                    final policy =
                        (data['policy'] as Map?)?.cast<String, dynamic>() ??
                        const {};
                    final configured =
                        (data['configured_accounts'] as Map?)
                            ?.cast<String, dynamic>() ??
                        const {};
                    final roleTotals =
                        (data['role_totals'] as Map?)
                            ?.cast<String, dynamic>() ??
                        const {};
                    final seller = (configured['seller'] as Map?)
                        ?.cast<String, dynamic>();
                    final admins =
                        (configured['admins'] as List<dynamic>? ?? const [])
                            .whereType<Map>()
                            .map((e) => Map<String, dynamic>.from(e))
                            .toList();

                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.verified_user_outlined),
                                const SizedBox(width: 8),
                                Text(
                                  'Role Governance',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                Chip(
                                  label: Text(
                                    'Admins: ${roleTotals['admins'] ?? 0}',
                                  ),
                                  avatar: const Icon(
                                    Icons.admin_panel_settings,
                                    size: 18,
                                  ),
                                ),
                                Chip(
                                  label: Text(
                                    'Sellers: ${roleTotals['sellers'] ?? 0}',
                                  ),
                                  avatar: const Icon(
                                    Icons.storefront_outlined,
                                    size: 18,
                                  ),
                                ),
                                Chip(
                                  label: Text(
                                    (policy['enforce_single_seller'] ??
                                                false) ==
                                            true
                                        ? 'Single Seller: Enforced'
                                        : 'Single Seller: Off',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Configured Seller: ${seller?['email'] ?? policy['seller_email'] ?? 'Not configured'}',
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Configured Admins: ${admins.isEmpty ? 'Not configured' : admins.map((a) => a['email']).join(', ')}',
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: () => context.go('/admin/customers'),
                              icon: const Icon(Icons.manage_accounts_outlined),
                              label: const Text('Review User Roles'),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  loading: () => const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ),
                  error: (e, _) => AdminErrorCard(_err(e)),
                ),
                const SizedBox(height: 12),
                if (_section == 'platform') ...[
                  const AdminSectionTitle('Business Information'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Business Profile',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _shopName,
                            decoration: const InputDecoration(
                              labelText: 'Shop Name',
                            ),
                          ),
                          TextField(
                            controller: _description,
                            decoration: const InputDecoration(
                              labelText: 'Description',
                            ),
                            maxLines: 2,
                          ),
                          TextField(
                            controller: _phone,
                            decoration: const InputDecoration(
                              labelText: 'Contact Phone',
                            ),
                          ),
                          TextField(
                            controller: _email,
                            decoration: const InputDecoration(
                              labelText: 'Contact Email',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (_section == 'payments') ...[
                  const AdminSectionTitle('Payment Configuration'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Cash on Delivery (CoD)',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          const AdminInlineHint(
                            'Define the exact payment collection instruction shown to customers.',
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _cod,
                            maxLines: 4,
                            decoration: const InputDecoration(
                              hintText:
                                  'Example: Prepare exact amount for COD.',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const AdminInlineHint(
                    'Finance Tip: Reconcile COD confirmations daily from the Orders page.',
                  ),
                ],
                if (_section == 'delivery') ...[
                  const AdminSectionTitle('Delivery Configuration'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Business Hours (JSON)',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          const AdminInlineHint(
                            'Use open/close or closed=true per day.',
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _businessHours,
                            maxLines: 8,
                            decoration: const InputDecoration(
                              hintText:
                                  '{"monday":{"open":"09:00","close":"18:00"}}',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Delivery Zones (JSON)',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          const AdminInlineHint(
                            'Example item -> {"name":"Zone A","fee":50,"max_distance_km":5}',
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _deliveryZones,
                            maxLines: 8,
                            decoration: const InputDecoration(
                              hintText: '[{"name":"Zone A","fee":50}]',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (_section == 'security') ...[
                  const AdminSectionTitle('Security & Compliance'),
                  const AdminInlineHint(
                    'Policy: Keep exactly one seller account and restricted admin emails in .env.',
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.security_outlined),
                      title: const Text('Role Restrictions'),
                      subtitle: const Text(
                        'Only configured seller/admin emails can hold protected roles.',
                      ),
                      trailing: const Icon(Icons.verified_outlined),
                    ),
                  ),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.gavel_outlined),
                      title: const Text('Operational Compliance'),
                      subtitle: const Text(
                        'Review payment disputes, COD confirmations, and order logs daily.',
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                const AdminSectionTitle('Operations Shortcuts'),
                _actionCard(
                  context: context,
                  title: 'Promotions',
                  subtitle: 'Create and manage discount campaigns',
                  icon: Icons.local_offer_outlined,
                  onTap: () => context.go('/admin/promotions'),
                ),
                _actionCard(
                  context: context,
                  title: 'Analytics & Reports',
                  subtitle: 'Review sales performance and trends',
                  icon: Icons.query_stats_outlined,
                  onTap: () => context.go('/admin/analytics'),
                ),
                _actionCard(
                  context: context,
                  title: 'Revenue Reports',
                  subtitle: 'Open date-filtered revenue summary',
                  icon: Icons.assessment_outlined,
                  onTap: () => context.go('/admin/reports'),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.save),
                  label: Text(_saving ? 'Saving...' : 'Save Settings'),
                ),
                const SizedBox(height: 10),
                FilledButton.tonalIcon(
                  onPressed: () async {
                    await ref.read(sessionProvider.notifier).signOut();
                    if (context.mounted) {
                      context.go('/login');
                    }
                  },
                  icon: const Icon(Icons.logout_outlined),
                  label: const Text('Logout Admin Session'),
                ),
              ],
            ),
    );
  }
}
