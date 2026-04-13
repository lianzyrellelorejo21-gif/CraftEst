import 'package:flutter/material.dart';

import '../../../../shared/theme/colors.dart';

class OrderTimeline extends StatelessWidget {
  const OrderTimeline({
    super.key,
    required this.steps,
    required this.currentStatus,
  });

  final List<String> steps;
  final String currentStatus;

  int _activeIndex() {
    final n = currentStatus.toLowerCase();
    final i = steps.indexWhere((s) => s.toLowerCase() == n);
    if (i >= 0) return i;
    if (n == 'completed') return steps.length - 1;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final active = _activeIndex();
    return Column(
      children: List.generate(steps.length, (i) {
        final isActive = i <= active;
        final title = steps[i];
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: isActive ? AppColors.sageDark : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isActive
                          ? AppColors.sageDark
                          : const Color(0xFFD2CEC5),
                    ),
                  ),
                  child: Icon(
                    isActive ? Icons.check : Icons.circle,
                    size: isActive ? 14 : 8,
                    color: isActive ? Colors.white : const Color(0xFFD2CEC5),
                  ),
                ),
                if (i < steps.length - 1)
                  Container(
                    width: 2,
                    height: 24,
                    color: isActive
                        ? AppColors.sageDark
                        : const Color(0xFFD2CEC5),
                  ),
              ],
            ),
            const SizedBox(width: 10),
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                title[0].toUpperCase() + title.substring(1),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: i == active ? FontWeight.w700 : FontWeight.w500,
                  color: i == active
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}
