import 'dart:ui' as ui show TextDirection;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../core/localization/locale_keys.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../data/models/education_models.dart';

enum AddEducationEntityType {
  school,
  university,
  faculty,
  department,
}

class AddEducationEntryResult {
  final String nameEn;
  final String nameAr;
  final String? gradeSystemId;
  final String? universityType;
  final String? academicYearSystemId;

  const AddEducationEntryResult({
    required this.nameEn,
    required this.nameAr,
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

  late String _selectedGradeSystemId;
  String _selectedUniversityType = 'public';
  String _selectedYearSystemId = 'years_4';
  String? _validationError;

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

    Navigator.of(context).pop(
      AddEducationEntryResult(
        nameEn: en.isNotEmpty ? en : ar,
        nameAr: ar.isNotEmpty ? ar : en,
        gradeSystemId: widget.entityType == AddEducationEntityType.school
            ? _selectedGradeSystemId
            : null,
        universityType: widget.entityType == AddEducationEntityType.university
            ? _selectedUniversityType
            : null,
        academicYearSystemId: widget.entityType == AddEducationEntityType.faculty
            ? _selectedYearSystemId
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = context.locale.languageCode == 'ar';

    return AlertDialog(
      backgroundColor: AppColors.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (widget.parentContextLabel != null &&
              widget.parentContextLabel!.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              widget.parentContextLabel!,
              style: const TextStyle(
                color: AppColors.primaryLight,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                LocaleKeys.eduNameEnLabel.tr(),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _nameEnController,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: InputDecoration(
                  hintText: 'e.g. Faculty of Engineering',
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
                onChanged: (_) {
                  if (_validationError != null) {
                    setState(() => _validationError = null);
                  }
                },
              ),
              const SizedBox(height: 12),
              Text(
                LocaleKeys.eduNameArLabel.tr(),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _nameArController,
                textDirection: ui.TextDirection.rtl,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: InputDecoration(
                  hintText: 'مثال: كلية الهندسة',
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
                onChanged: (_) {
                  if (_validationError != null) {
                    setState(() => _validationError = null);
                  }
                },
              ),
              if (widget.entityType == AddEducationEntityType.school &&
                  widget.gradeSystems.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  LocaleKeys.eduSchoolSystemLabel.tr(),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: _selectedGradeSystemId,
                  isExpanded: true,
                  dropdownColor: AppColors.surface,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                  items: widget.gradeSystems
                      .map(
                        (gs) => DropdownMenuItem<String>(
                          value: gs.id,
                          child: Text(
                            gs.localizedName(isArabic),
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedGradeSystemId = val);
                    }
                  },
                ),
              ],
              if (widget.entityType == AddEducationEntityType.university) ...[
                const SizedBox(height: 14),
                Text(
                  LocaleKeys.eduUniversityTypeLabel.tr(),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: _selectedUniversityType,
                  isExpanded: true,
                  dropdownColor: AppColors.surface,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'public',
                      child: Text(
                        LocaleKeys.eduTypePublic.tr(),
                        style: const TextStyle(color: AppColors.textPrimary),
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'national',
                      child: Text(
                        LocaleKeys.eduTypeNational.tr(),
                        style: const TextStyle(color: AppColors.textPrimary),
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'private',
                      child: Text(
                        LocaleKeys.eduTypePrivate.tr(),
                        style: const TextStyle(color: AppColors.textPrimary),
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'technological',
                      child: Text(
                        LocaleKeys.eduTypeTech.tr(),
                        style: const TextStyle(color: AppColors.textPrimary),
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'custom',
                      child: Text(
                        LocaleKeys.eduTypeOther.tr(),
                        style: const TextStyle(color: AppColors.textPrimary),
                      ),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedUniversityType = val);
                    }
                  },
                ),
              ],
              if (widget.entityType == AddEducationEntityType.faculty) ...[
                const SizedBox(height: 14),
                Text(
                  LocaleKeys.eduFacultyDurationLabel.tr(),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: _selectedYearSystemId,
                  isExpanded: true,
                  dropdownColor: AppColors.surface,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'years_4',
                      child: Text(
                        LocaleKeys.eduDuration4.tr(),
                        style: const TextStyle(color: AppColors.textPrimary),
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'years_5_eng',
                      child: Text(
                        LocaleKeys.eduDuration5Eng.tr(),
                        style: const TextStyle(color: AppColors.textPrimary),
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'years_5',
                      child: Text(
                        LocaleKeys.eduDuration5.tr(),
                        style: const TextStyle(color: AppColors.textPrimary),
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'years_6',
                      child: Text(
                        LocaleKeys.eduDuration6.tr(),
                        style: const TextStyle(color: AppColors.textPrimary),
                      ),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedYearSystemId = val);
                    }
                  },
                ),
              ],
              if (_validationError != null) ...[
                const SizedBox(height: 10),
                Text(
                  _validationError!,
                  style: const TextStyle(
                    color: AppColors.error,
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.primaryLight.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.primaryLight,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        LocaleKeys.eduPendingNote.tr(),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            LocaleKeys.cancel.tr(),
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          child: Text(
            LocaleKeys.eduSaveAndSelect.tr(),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
