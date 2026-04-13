import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../shared/theme/colors.dart';
import '../../../../shared/widgets/error_widget.dart';
import '../../../../shared/widgets/loading_widget.dart';
import '../../../cart/presentation/providers/cart_provider.dart';
import '../../../orders/presentation/providers/order_provider.dart';
import '../../data/models/delivery_address_model.dart';
import '../providers/checkout_providers.dart';

class CheckoutPage extends ConsumerStatefulWidget {
  const CheckoutPage({super.key});

  @override
  ConsumerState<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends ConsumerState<CheckoutPage> {
  String? _selectedAddressId;
  final _notes = TextEditingController();
  final _street = TextEditingController();
  final _city = TextEditingController();
  var _submitting = false;
  var _showNewAddress = false;

  @override
  void dispose() {
    _notes.dispose();
    _street.dispose();
    _city.dispose();
    super.dispose();
  }

  String _defaultAddressId(List<DeliveryAddressModel> addresses) {
    for (final a in addresses) {
      if (a.isDefault) return a.id;
    }
    return addresses.first.id;
  }

  Future<void> _placeOrder() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      final ds = ref.read(addressDatasourceProvider);
      final addresses = ref.read(addressesProvider).valueOrNull ?? [];
      final useNew = addresses.isEmpty || _showNewAddress;
      late String addressId;
      if (useNew) {
        if (_street.text.trim().isEmpty || _city.text.trim().isEmpty) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Enter street and city for delivery.'),
              ),
            );
          }
          setState(() => _submitting = false);
          return;
        }
        final created = await ds.createAddress(
          streetAddress: _street.text.trim(),
          city: _city.text.trim(),
          label: 'Home',
          isDefault: true,
        );
        addressId = created.id;
      } else {
        addressId = _selectedAddressId ?? _defaultAddressId(addresses);
      }
      final order = await ref
          .read(orderRepositoryProvider)
          .createOrder(
            deliveryAddressId: addressId,
            specialInstructions: _notes.text.trim().isEmpty
                ? null
                : _notes.text.trim(),
          );
      ref.invalidate(cartProvider);
      ref.invalidate(ordersProvider);
      ref.invalidate(addressesProvider);
      if (mounted) {
        context.go('/orders/${order.id}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartAsync = ref.watch(cartProvider);
    final addrAsync = ref.watch(addressesProvider);

    return Scaffold(
      backgroundColor: AppColors.warmWhite,
      appBar: AppBar(
        backgroundColor: AppColors.warmWhite,
        title: const Text('Checkout'),
      ),
      body: cartAsync.when(
        data: (items) {
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE5E1D8)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.shopping_cart_outlined,
                        size: 42,
                        color: AppColors.sageDark,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Cart is empty',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Add some flowers before checkout.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
          final subtotal = items.fold<num>(0, (a, i) => a + i.lineTotal);
          final deliveryFee = subtotal >= 1500 ? 0.0 : 120.0;
          final total = subtotal + deliveryFee;

          return addrAsync.when(
            data: (addresses) {
              final effectiveAddress =
                  _selectedAddressId ??
                  (addresses.isNotEmpty ? _defaultAddressId(addresses) : null);
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                children: [
                  _SectionCard(
                    title: 'Order Summary',
                    child: Column(
                      children: [
                        ...items.map(
                          (i) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    i.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Text(
                                  'x${i.quantity}',
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  formatMoney(i.lineTotal),
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Divider(height: 1),
                        const SizedBox(height: 10),
                        _AmountRow(
                          label: 'Subtotal',
                          value: formatMoney(subtotal),
                        ),
                        const SizedBox(height: 5),
                        _AmountRow(
                          label: 'Delivery fee',
                          value: deliveryFee == 0
                              ? 'Free'
                              : formatMoney(deliveryFee),
                        ),
                        const SizedBox(height: 6),
                        _AmountRow(
                          label: 'Total',
                          value: formatMoney(total),
                          emphasize: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  _SectionCard(
                    title: 'Payment',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.payments_outlined,
                          color: AppColors.sageDark,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Cash on Delivery',
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  _SectionCard(
                    title: 'Delivery Address',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (addresses.isNotEmpty) ...[
                          DropdownButtonFormField<String>(
                            initialValue: effectiveAddress,
                            decoration: const InputDecoration(
                              labelText: 'Deliver to',
                            ),
                            items: addresses
                                .map(
                                  (a) => DropdownMenuItem(
                                    value: a.id,
                                    child: Text(
                                      a.label != null
                                          ? '${a.label} - ${a.oneLine}'
                                          : a.oneLine,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) =>
                                setState(() => _selectedAddressId = v),
                          ),
                          TextButton(
                            onPressed: () => setState(
                              () => _showNewAddress = !_showNewAddress,
                            ),
                            child: Text(
                              _showNewAddress
                                  ? 'Hide New Address'
                                  : 'Use a New Address',
                            ),
                          ),
                        ] else
                          Text(
                            'Add your delivery address below.',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: AppColors.textSecondary),
                          ),
                        if (_showNewAddress || addresses.isEmpty) ...[
                          TextField(
                            controller: _street,
                            decoration: const InputDecoration(
                              labelText: 'Street address',
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _city,
                            decoration: const InputDecoration(
                              labelText: 'City',
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  _SectionCard(
                    title: 'Delivery Notes',
                    child: TextField(
                      controller: _notes,
                      decoration: const InputDecoration(
                        hintText: 'Optional instructions for delivery',
                        alignLabelWithHint: true,
                      ),
                      maxLines: 3,
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: _submitting ? null : _placeOrder,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.sageDark,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _submitting
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Place Order'),
                  ),
                ],
              );
            },
            loading: () => const LoadingWidget(),
            error: (e, _) => AppErrorWidget(
              message: e.toString(),
              onRetry: () => ref.invalidate(addressesProvider),
            ),
          );
        },
        loading: () => const LoadingWidget(),
        error: (e, _) => AppErrorWidget(message: e.toString()),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E1D8)),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: emphasize ? AppColors.textPrimary : AppColors.textSecondary,
            fontWeight: emphasize ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: emphasize ? AppColors.sageDark : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
