import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';

class AuthDropdownField extends StatelessWidget {
  final String label;
  final String hintText;
  final IconData icon;
  final String? value;
  final List<String> options;
  final ValueChanged<String?> onChanged;
  final String validationMessage;
  final bool isRequired;

  const AuthDropdownField({
    super.key,
    required this.label,
    required this.hintText,
    required this.icon,
    required this.value,
    required this.options,
    required this.onChanged,
    required this.validationMessage,
    this.isRequired = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          decoration: InputDecoration(
            hintText: hintText,
            prefixIcon: Icon(icon, color: AppColors.textSecondary),
          ),
          items: options
              .map(
                (option) => DropdownMenuItem<String>(
                  value: option,
                  child: Text(
                    option,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.textPrimary),
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
          validator: (selected) =>
              isRequired && (selected == null || selected.isEmpty)
              ? validationMessage
              : null,
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
