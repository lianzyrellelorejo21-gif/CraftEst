import 'package:flutter/material.dart';

import '../../../../shared/theme/colors.dart';

class OrderStatusBadge extends StatelessWidget {
  const OrderStatusBadge({super.key, required this.status});

  final String status;

  Color _bg(String s) {
    switch (s.toLowerCase()) {
      case 'pending':
        return const Color(0xFFFFF2D9);
      case 'processing':
      case 'ready':
        return const Color(0xFFDDEBFF);
      case 'delivered':
      case 'completed':
        return const Color(0xFFDDF0DE);
      case 'cancelled':
      case 'failed':
        return const Color(0xFFFFDFDF);
      default:
        return AppColors.cream;
    }
  }

  Color _fg(String s) {
    switch (s.toLowerCase()) {
      case 'pending':
        return const Color(0xFF8C6300);
      case 'processing':
      case 'ready':
        return const Color(0xFF245CA8);
      case 'delivered':
      case 'completed':
        return const Color(0xFF2F6E32);
      case 'cancelled':
      case 'failed':
        return const Color(0xFF9D2F2F);
      default:
        return AppColors.textPrimary;
    }
  }

  IconData _icon(String s) {
    switch (s.toLowerCase()) {
      case 'pending':
        return Icons.schedule;
      case 'processing':
        return Icons.inventory_2_outlined;
      case 'ready':
        return Icons.local_shipping_outlined;
      case 'delivered':
      case 'completed':
        return Icons.check_circle_outline;
      case 'cancelled':
      case 'failed':
        return Icons.cancel_outlined;
      default:
        return Icons.circle_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final normalized = status.isEmpty
        ? 'Unknown'
        : '${status[0].toUpperCase()}${status.substring(1).toLowerCase()}';
    final bg = _bg(status);
    final fg = _fg(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_icon(status), size: 14, color: fg),
          const SizedBox(width: 6),
          Text(
            normalized,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
