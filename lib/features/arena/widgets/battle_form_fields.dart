import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';

class BattleSectionTitle extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool muted;

  const BattleSectionTitle({
    super.key,
    required this.icon,
    required this.label,
    this.muted = false,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final color = muted ? AppColors.textMuted : AppColors.textSecondary;
    return Row(
      children: [
        Icon(icon, size: 15.sp, color: color),
        SizedBox(width: 6.w),
        Text(
          label,
          style: textTheme.labelLarge?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
            fontSize: 13.sp,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }
}

class BattleDropdownField<T> extends StatelessWidget {
  final String label;
  final IconData icon;
  final T value;
  final bool enabled;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const BattleDropdownField({
    super.key,
    required this.label,
    required this.icon,
    required this.value,
    required this.enabled,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final radius = AppConstants.innerCardRadius.r;
    return DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      icon: Icon(
        Icons.keyboard_arrow_down_rounded,
        size: 20.sp,
        color: AppColors.textSecondary,
      ),
      style: textTheme.bodyMedium?.copyWith(
        color: AppColors.textPrimary,
        fontSize: 13.sp,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: textTheme.bodySmall?.copyWith(
          color: AppColors.textSecondary,
          fontSize: 12.sp,
        ),
        floatingLabelStyle: textTheme.bodySmall?.copyWith(
          color: AppColors.primaryLight,
          fontSize: 12.sp,
          fontWeight: FontWeight.w600,
        ),
        prefixIcon: Icon(icon, size: 18.sp, color: AppColors.textMuted),
        filled: true,
        fillColor: enabled
            ? AppColors.surfaceCard
            : AppColors.surfaceCard.withValues(alpha: 0.5),
        contentPadding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: AppColors.border),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: AppColors.border.withValues(alpha: 0.5)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: const BorderSide(color: AppColors.primaryLight, width: 1.4),
        ),
      ),
      items: items,
      onChanged: enabled ? onChanged : null,
    );
  }
}
