import 'dart:ui' as ui show TextDirection;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../../core/localization/locale_keys.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../data/models/education_models.dart';

enum AddEducationEntityType { school, university, faculty, department }

class AddEducationEntryResult {
  final String nameEn;
  final String nameAr;
  final String? schoolDomain;
  final String? gradeSystemId;
  final String? universityType;
  final String? academicYearSystemId;

  const AddEducationEntryResult({
    required this.nameEn,
    required this.nameAr,
    this.schoolDomain,
    this.gradeSystemId,
    this.universityType,
    this.academicYearSystemId,
  });
}

class AddEducationEntryDialog extends StatefulWidget {
  final AddEducationEntityType entityType;
  final String? parentContextLabel;
  final List<EducationGradeSystem> gradeSystems;

  const AddEducationEntryDialog({
    super.key,
    required this.entityType,
    this.parentContextLabel,
    this.gradeSystems = const [],
  });

  static Future<AddEducationEntryResult?> show(
    BuildContext context, {
    required AddEducationEntityType entityType,
    String? parentContextLabel,
    List<EducationGradeSystem> gradeSystems = const [],
  }) {
    return showDialog<AddEducationEntryResult>(
      context: context,
      builder: (dialogContext) => AddEducationEntryDialog(
        entityType: entityType,
        parentContextLabel: parentContextLabel,
        gradeSystems: gradeSystems,
      ),
    );
  }

  @override
  State<AddEducationEntryDialog> createState() =>
      _AddEducationEntryDialogState();
}

class _AddEducationEntryDialogState extends State<AddEducationEntryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameEnController = TextEditingController();
  final _nameArController = TextEditingController();
  final _schoolDomainController = TextEditingController();

  late String _selectedGradeSystemId;
  String _selectedUniversityType = 'public';
  String _selectedYearSystemId = 'years_4';
  String? _validationError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedGradeSystemId = widget.gradeSystems.isNotEmpty
        ? widget.gradeSystems.first.id
        : 'general_secondary_3';
  }

  @override
  void dispose() {
    _nameEnController.dispose();
    _nameArController.dispose();
    _schoolDomainController.dispose();
    super.dispose();
  }

  String get _title {
    switch (widget.entityType) {
      case AddEducationEntityType.school:
        return LocaleKeys.eduAddNewSchool.tr();
      case AddEducationEntityType.university:
        return LocaleKeys.eduAddNewUniversity.tr();
      case AddEducationEntityType.faculty:
        return LocaleKeys.eduAddNewFaculty.tr();
      case AddEducationEntityType.department:
        return LocaleKeys.eduAddNewDepartment.tr();
    }
  }

  void _submit() {
    final en = _nameEnController.text.trim();
    final ar = _nameArController.text.trim();
    if (en.isEmpty && ar.isEmpty) {
      setState(() {
        _validationError = LocaleKeys.eduNameRequired.tr();
      });
      return;
    }

    setState(() => _isSubmitting = true);

    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      final domain = _schoolDomainController.text.trim();
      Navigator.of(context).pop(
        AddEducationEntryResult(
          nameEn: en.isNotEmpty ? en : ar,
          nameAr: ar.isNotEmpty ? ar : en,
          schoolDomain: widget.entityType == AddEducationEntityType.school &&
                  domain.isNotEmpty
              ? domain
              : null,
          gradeSystemId: widget.entityType == AddEducationEntityType.school
              ? _selectedGradeSystemId
              : null,
          universityType: widget.entityType == AddEducationEntityType.university
              ? _selectedUniversityType
              : null,
          academicYearSystemId:
              widget.entityType == AddEducationEntityType.faculty
              ? _selectedYearSystemId
              : null,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = context.locale.languageCode == 'ar';

    return Dialog(
      backgroundColor: AppColors.surfaceCard,
      insetPadding: EdgeInsets.symmetric(horizontal: 24.w),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24.r),
        side: BorderSide(color: AppColors.border.withValues(alpha: 0.7)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(22.w, 24.h, 22.w, 20.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header with icon
            Center(
              child: Container(
                width: 56.w,
                height: 56.w,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.primaryLight.withValues(alpha: 0.4),
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  _getIconForType(),
                  color: AppColors.primaryLight,
                  size: 26.sp,
                ),
              ),
            ),
            SizedBox(height: 14.h),
            // Title
            Text(
              _title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 17.sp,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (widget.parentContextLabel != null &&
                widget.parentContextLabel!.trim().isNotEmpty) ...[
              SizedBox(height: 4.h),
              Text(
                widget.parentContextLabel!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.primaryLight,
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            SizedBox(height: 20.h),
            // Form
            Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    LocaleKeys.eduNameEnLabel.tr(),
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  TextField(
                    controller: _nameEnController,
                    enabled: !_isSubmitting,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14.sp,
                    ),
                    decoration: InputDecoration(
                      hintText: 'e.g. Faculty of Engineering',
                      hintStyle: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13.sp,
                      ),
                      filled: true,
                      fillColor: AppColors.surface,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 13.h,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14.r),
                        borderSide: BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14.r),
                        borderSide: BorderSide(
                          color: AppColors.border.withValues(alpha: 0.65),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14.r),
                        borderSide: const BorderSide(
                          color: AppColors.primaryLight,
                          width: 1.5,
                        ),
                      ),
                    ),
                    onChanged: (_) {
                      if (_validationError != null) {
                        setState(() => _validationError = null);
                      }
                    },
                  ),
                  SizedBox(height: 12.h),
                  Text(
                    LocaleKeys.eduNameArLabel.tr(),
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  TextField(
                    controller: _nameArController,
                    enabled: !_isSubmitting,
                    textDirection: ui.TextDirection.rtl,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14.sp,
                    ),
                    decoration: InputDecoration(
                      hintText: 'مثال: كلية الهندسة',
                      hintStyle: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13.sp,
                      ),
                      filled: true,
                      fillColor: AppColors.surface,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 13.h,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14.r),
                        borderSide: BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14.r),
                        borderSide: BorderSide(
                          color: AppColors.border.withValues(alpha: 0.65),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14.r),
                        borderSide: const BorderSide(
                          color: AppColors.primaryLight,
                          width: 1.5,
                        ),
                      ),
                    ),
                    onChanged: (_) {
                      if (_validationError != null) {
                        setState(() => _validationError = null);
                      }
                    },
                  ),
                  if (widget.entityType == AddEducationEntityType.school) ...[
                    SizedBox(height: 12.h),
                    Text(
                      LocaleKeys.eduSchoolDomainLabel.tr(),
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    TextField(
                      controller: _schoolDomainController,
                      enabled: !_isSubmitting,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14.sp,
                      ),
                      decoration: InputDecoration(
                        hintText: LocaleKeys.eduSchoolDomainHint.tr(),
                        hintStyle: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13.sp,
                        ),
                        filled: true,
                        fillColor: AppColors.surface,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 13.h,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14.r),
                          borderSide: BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14.r),
                          borderSide: BorderSide(
                            color: AppColors.border.withValues(alpha: 0.65),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14.r),
                          borderSide: const BorderSide(
                            color: AppColors.primaryLight,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (widget.entityType == AddEducationEntityType.school &&
                      widget.gradeSystems.isNotEmpty) ...[
                    SizedBox(height: 14.h),
                    Text(
                      LocaleKeys.eduSchoolSystemLabel.tr(),
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    AbsorbPointer(
                      absorbing: _isSubmitting,
                      child: DropdownButtonFormField<String>(
                        value: _selectedGradeSystemId,
                        isExpanded: true,
                        dropdownColor: AppColors.surface,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: AppColors.surface,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 14.w,
                            vertical: 13.h,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14.r),
                            borderSide: BorderSide(color: AppColors.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14.r),
                            borderSide: BorderSide(
                              color: AppColors.border.withValues(alpha: 0.65),
                            ),
                          ),
                        ),
                        items: widget.gradeSystems
                            .map(
                              (gs) => DropdownMenuItem<String>(
                                value: gs.id,
                                child: Text(
                                  gs.localizedName(isArabic),
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 13.sp,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: _isSubmitting
                            ? null
                            : (val) {
                                if (val != null) {
                                  setState(() => _selectedGradeSystemId = val);
                                }
                              },
                      ),
                    ),
                  ],
                  if (widget.entityType ==
                      AddEducationEntityType.university) ...[
                    SizedBox(height: 14.h),
                    Text(
                      LocaleKeys.eduUniversityTypeLabel.tr(),
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    AbsorbPointer(
                      absorbing: _isSubmitting,
                      child: DropdownButtonFormField<String>(
                        value: _selectedUniversityType,
                        isExpanded: true,
                        dropdownColor: AppColors.surface,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: AppColors.surface,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 14.w,
                            vertical: 13.h,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14.r),
                            borderSide: BorderSide(color: AppColors.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14.r),
                            borderSide: BorderSide(
                              color: AppColors.border.withValues(alpha: 0.65),
                            ),
                          ),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 'public',
                            child: Text(
                              LocaleKeys.eduTypePublic.tr(),
                              style: TextStyle(color: AppColors.textPrimary),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'national',
                            child: Text(
                              LocaleKeys.eduTypeNational.tr(),
                              style: TextStyle(color: AppColors.textPrimary),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'private',
                            child: Text(
                              LocaleKeys.eduTypePrivate.tr(),
                              style: TextStyle(color: AppColors.textPrimary),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'technological',
                            child: Text(
                              LocaleKeys.eduTypeTech.tr(),
                              style: TextStyle(color: AppColors.textPrimary),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'custom',
                            child: Text(
                              LocaleKeys.eduTypeOther.tr(),
                              style: TextStyle(color: AppColors.textPrimary),
                            ),
                          ),
                        ],
                        onChanged: _isSubmitting
                            ? null
                            : (val) {
                                if (val != null) {
                                  setState(() => _selectedUniversityType = val);
                                }
                              },
                      ),
                    ),
                  ],
                  if (widget.entityType == AddEducationEntityType.faculty) ...[
                    SizedBox(height: 14.h),
                    Text(
                      LocaleKeys.eduFacultyDurationLabel.tr(),
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    AbsorbPointer(
                      absorbing: _isSubmitting,
                      child: DropdownButtonFormField<String>(
                        value: _selectedYearSystemId,
                        isExpanded: true,
                        dropdownColor: AppColors.surface,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: AppColors.surface,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 14.w,
                            vertical: 13.h,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14.r),
                            borderSide: BorderSide(color: AppColors.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14.r),
                            borderSide: BorderSide(
                              color: AppColors.border.withValues(alpha: 0.65),
                            ),
                          ),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 'years_4',
                            child: Text(
                              LocaleKeys.eduDuration4.tr(),
                              style: TextStyle(color: AppColors.textPrimary),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'years_5_eng',
                            child: Text(
                              LocaleKeys.eduDuration5Eng.tr(),
                              style: TextStyle(color: AppColors.textPrimary),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'years_5',
                            child: Text(
                              LocaleKeys.eduDuration5.tr(),
                              style: TextStyle(color: AppColors.textPrimary),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'years_6',
                            child: Text(
                              LocaleKeys.eduDuration6.tr(),
                              style: TextStyle(color: AppColors.textPrimary),
                            ),
                          ),
                        ],
                        onChanged: _isSubmitting
                            ? null
                            : (val) {
                                if (val != null) {
                                  setState(() => _selectedYearSystemId = val);
                                }
                              },
                      ),
                    ),
                  ],
                  if (_validationError != null) ...[
                    SizedBox(height: 10.h),
                    Text(
                      _validationError!,
                      style: TextStyle(color: AppColors.error, fontSize: 12.sp),
                    ),
                  ],
                  SizedBox(height: 16.h),
                  // Info note
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 10.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: AppColors.primaryLight.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: AppColors.primaryLight,
                          size: 16.sp,
                        ),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: Text(
                            LocaleKeys.eduPendingNote.tr(),
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11.5.sp,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 20.h),
            // Actions
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 44.h,
                    child: OutlinedButton(
                      onPressed: _isSubmitting
                          ? null
                          : () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.surface,
                        padding: EdgeInsets.zero,
                        side: BorderSide(
                          color: AppColors.border.withValues(alpha: 0.7),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20.r),
                        ),
                      ),
                      child: Text(
                        LocaleKeys.cancel.tr(),
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: SizedBox(
                    height: 44.h,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20.r),
                        gradient: const LinearGradient(
                          colors: [AppColors.primary, AppColors.secondary],
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20.r),
                          onTap: _isSubmitting ? null : _submit,
                          child: Center(
                            child: _isSubmitting
                                ? SizedBox(
                                    width: 20.w,
                                    height: 20.w,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 8.w,
                                    ),
                                    child: Text(
                                      LocaleKeys.eduSaveAndSelect.tr(),
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 13.sp,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData _getIconForType() {
    switch (widget.entityType) {
      case AddEducationEntityType.school:
        return Icons.apartment_rounded;
      case AddEducationEntityType.university:
        return Icons.account_balance_rounded;
      case AddEducationEntityType.faculty:
        return Icons.domain_outlined;
      case AddEducationEntityType.department:
        return Icons.category_outlined;
    }
  }
}
