import 'package:flutter/material.dart';

/// Centers content and caps width so forms look like a phone column on desktop/web.
class MobileContent extends StatelessWidget {
  const MobileContent({
    super.key,
    required this.child,
    this.maxWidth = 400,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: SingleChildScrollView(
        padding: padding,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      ),
    );
  }
}
