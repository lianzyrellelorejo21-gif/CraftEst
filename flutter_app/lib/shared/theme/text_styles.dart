import 'package:flutter/material.dart';

class AppTextStyles {
  static TextStyle titleLarge(BuildContext context) => Theme.of(
    context,
  ).textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w600);
}
