import 'package:flutter/material.dart';

class CustomInputField extends StatelessWidget {
  const CustomInputField({
    super.key,
    required this.controller,
    required this.label,
    this.obscure = false,
    this.enableObscureToggle = false,
    this.onObscureToggle,
    this.keyboardType,
    this.validator,
  });
  final TextEditingController controller;
  final String label;
  final bool obscure;
  final bool enableObscureToggle;
  final VoidCallback? onObscureToggle;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: enableObscureToggle
            ? IconButton(
                onPressed: onObscureToggle,
                icon: Icon(
                  obscure
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
              )
            : null,
      ),
    );
  }
}
