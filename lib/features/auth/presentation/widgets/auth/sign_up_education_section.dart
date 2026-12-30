import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../core/di/service_locator.dart';
import '../../../../../core/localization/locale_keys.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/widgets/app_snackbar.dart';
import '../../../data/models/education_models.dart';
import '../../../data/repositories/education_repository.dart';
import 'add_education_entry_dialog.dart';
import 'searchable_education_field.dart';

class SignUpEducationSection extends StatefulWidget {
  final EducationSelection selection;
  final ValueChanged<EducationSelection> onChanged;
  final bool showValidationErrors;

  const SignUpEducationSection({
    super.key,
    required this.selection,
    required this.onChanged,
    this.showValidationErrors = false,
  });

  @override
  State<SignUpEducationSection> createState() => _SignUpEducationSectionState();
}

class _SignUpEducationSectionState extends State<SignUpEducationSection> {
  late final EducationRepository _repository;

  List<EducationGradeSystem> _gradeSystems = const [];
  List<EducationSchool> _schools = const [];
  List<EducationGradeOption> _grades = const [];
  List<EducationUniversity> _universities = const [];
  List<EducationFaculty> _faculties = const [];
  List<EducationDepartment> _departments = const [];
  List<EducationAcademicYearOption> _academicYears = const [];

  bool _loadingSchools = false;
  bool _loadingGrades = false;
  bool _loadingUniversities = false;
  bool _loadingFaculties = false;
  bool _loadingDepartments = false;
  bool _loadingAcademicYears = false;

  late final List<int> _graduationYears;

  @override
  void initState() {
    super.initState();
    _repository = getIt<EducationRepository>();
    final currentYear = DateTime.now().year;
    _graduationYears = List<int>.generate(
      currentYear - 1969 + 2,
      (i) => (currentYear + 2) - i,
    );
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _loadingSchools = true;
      _loadingUniversities = true;
    });

    try {
      await _repository.initialize();
      final results = await Future.wait([
        _repository.getGradeSystems(),
        _repository.getSchools(),
        _repository.getUniversities(),
      ]);

      if (!mounted) return;
      setState(() {
        _gradeSystems = results[0] as List<EducationGradeSystem>;
        _schools = results[1] as List<EducationSchool>;
        _universities = results[2] as List<EducationUniversity>;
        _loadingSchools = false;
        _loadingUniversities = false;
      });

      // After initial seed/remote sync completes, refresh lists in case new
      // remote entries were pulled into local SQLite.
      unawaited(
        _repository.syncAllPendingAndCatalog().then((_) async {
          if (!mounted) return;
          final refreshed = await Future.wait([
            _repository.getGradeSystems(),
            _repository.getSchools(),
            _repository.getUniversities(),
          ]);
          if (!mounted) return;
          setState(() {
            _gradeSystems = refreshed[0] as List<EducationGradeSystem>;
            _schools = refreshed[1] as List<EducationSchool>;
            _universities = refreshed[2] as List<EducationUniversity>;
          });
        }),
      );
    } catch (e) {
      debugPrint('[SIGNUP_EDU] Initial load failed: $e');
      if (!mounted) return;
      setState(() {
        _loadingSchools = false;
        _loadingUniversities = false;
      });
    }
  }

  void _onStatusSelected(EducationStatus newStatus) {
    if (widget.selection.status == newStatus) return;

    if (newStatus == EducationStatus.schoolStudent) {
      setState(() {
        _faculties = const [];
        _departments = const [];
        _academicYears = const [];
      });
      widget.onChanged(EducationSelection(status: newStatus));
    } else {
      // Preserve selected university/faculty/department when switching between University Student & Graduated,
      // while resetting year/graduation year appropriately.
      final prev = widget.selection;
      if (prev.status == EducationStatus.schoolStudent) {
        setState(() {
          _grades = const [];
          _faculties = const [];
          _departments = const [];
          _academicYears = const [];
        });
        widget.onChanged(EducationSelection(status: newStatus));
      } else {
        widget.onChanged(
          EducationSelection(
            status: newStatus,
            university: prev.university,
            faculty: prev.faculty,
            department: prev.department,
          ),
        );
        if (newStatus == EducationStatus.universityStudent &&
            prev.faculty != null &&
            _academicYears.isEmpty) {
          _loadAcademicYears(prev.faculty!);
        }
      }
    }
  }

  Future<void> _onSchoolSelected(EducationSchool school) async {
    widget.onChanged(
      EducationSelection(status: EducationStatus.schoolStudent, school: school),
    );
    await _loadGrades(school);
  }

  Future<void> _loadGrades(EducationSchool school) async {
    setState(() {
      _loadingGrades = true;
      _grades = const [];
    });
    try {
      final grades = await _repository.getGradesForSchool(school);
      if (!mounted) return;
      setState(() {
        _grades = grades;
        _loadingGrades = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingGrades = false);
    }
  }

  Future<void> _onUniversitySelected(EducationUniversity university) async {
    widget.onChanged(
      EducationSelection(
        status: widget.selection.status,
        university: university,
      ),
    );
    setState(() {
      _faculties = const [];
      _departments = const [];
      _academicYears = const [];
      _loadingFaculties = true;
    });
    try {
      final faculties = await _repository.getFacultiesForUniversity(
        university.id,
      );
      if (!mounted) return;
      setState(() {
        _faculties = faculties;
        _loadingFaculties = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingFaculties = false);
    }
  }

  Future<void> _onFacultySelected(EducationFaculty faculty) async {
    widget.onChanged(
      widget.selection.copyWith(
        faculty: faculty,
        clearDepartment: true,
        clearAcademicYear: true,
        clearGraduationYear: true,
      ),
    );
    setState(() {
      _departments = const [];
      _academicYears = const [];
      _loadingDepartments = true;
    });
    try {
      final departments = await _repository.getDepartmentsForFaculty(
        faculty.id,
      );
      if (!mounted) return;
      setState(() {
        _departments = departments;
        _loadingDepartments = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingDepartments = false);
    }

    if (widget.selection.status == EducationStatus.universityStudent) {
      await _loadAcademicYears(faculty);
    }
  }

  Future<void> _onDepartmentSelected(EducationDepartment department) async {
    widget.onChanged(
      widget.selection.copyWith(
        department: department,
        clearAcademicYear: true,
        clearGraduationYear: true,
      ),
    );
    if (widget.selection.status == EducationStatus.universityStudent &&
        widget.selection.faculty != null &&
        _academicYears.isEmpty) {
      await _loadAcademicYears(widget.selection.faculty!);
    }
  }

  Future<void> _loadAcademicYears(EducationFaculty faculty) async {
    setState(() {
      _loadingAcademicYears = true;
      _academicYears = const [];
    });
    try {
      final years = await _repository.getAcademicYearsForFaculty(faculty);
      if (!mounted) return;
      setState(() {
        _academicYears = years;
        _loadingAcademicYears = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingAcademicYears = false);
    }
  }

  Future<void> _handleAddNewSchool() async {
    final result = await AddEducationEntryDialog.show(
      context,
      entityType: AddEducationEntityType.school,
      gradeSystems: _gradeSystems,
    );
    if (result == null || !mounted) return;

    try {
      final created = await _repository.addCustomSchool(
        nameEn: result.nameEn,
        nameAr: result.nameAr,
        schoolDomain: result.schoolDomain,
        gradeSystemId: result.gradeSystemId ?? 'general_secondary_3',
      );
      final refreshed = await _repository.getSchools();
      if (!mounted) return;
      setState(() => _schools = refreshed);
      await _onSchoolSelected(created);
    } on DuplicateEducationEntryException catch (dup) {
      if (!mounted) return;
      _showInfoSnackBar(LocaleKeys.eduDuplicateEntry.tr());
      if (dup.existingEntry is EducationSchool) {
        final refreshed = await _repository.getSchools();
        if (!mounted) return;
        setState(() => _schools = refreshed);
        await _onSchoolSelected(dup.existingEntry as EducationSchool);
      }
    }
  }

  Future<void> _handleAddNewUniversity() async {
    final result = await AddEducationEntryDialog.show(
      context,
      entityType: AddEducationEntityType.university,
    );
    if (result == null || !mounted) return;

    try {
      final created = await _repository.addCustomUniversity(
        nameEn: result.nameEn,
        nameAr: result.nameAr,
        type: result.universityType ?? 'custom',
      );
      final refreshed = await _repository.getUniversities();
      if (!mounted) return;
      setState(() => _universities = refreshed);
      await _onUniversitySelected(created);
    } on DuplicateEducationEntryException catch (dup) {
      if (!mounted) return;
      _showInfoSnackBar(LocaleKeys.eduDuplicateEntry.tr());
      if (dup.existingEntry is EducationUniversity) {
        final refreshed = await _repository.getUniversities();
        if (!mounted) return;
        setState(() => _universities = refreshed);
        await _onUniversitySelected(dup.existingEntry as EducationUniversity);
      }
    }
  }

  Future<void> _handleAddNewFaculty() async {
    final univ = widget.selection.university;
    if (univ == null) return;
    final isArabic = context.locale.languageCode == 'ar';

    final result = await AddEducationEntryDialog.show(
      context,
      entityType: AddEducationEntityType.faculty,
      parentContextLabel: univ.localizedName(isArabic),
    );
    if (result == null || !mounted) return;

    try {
      final created = await _repository.addCustomFaculty(
        universityId: univ.id,
        nameEn: result.nameEn,
        nameAr: result.nameAr,
        academicYearSystemId: result.academicYearSystemId ?? 'years_4',
      );
      final refreshed = await _repository.getFacultiesForUniversity(univ.id);
      if (!mounted) return;
      setState(() => _faculties = refreshed);
      await _onFacultySelected(created);
    } on DuplicateEducationEntryException catch (dup) {
      if (!mounted) return;
      _showInfoSnackBar(LocaleKeys.eduDuplicateEntry.tr());
      if (dup.existingEntry is EducationFaculty) {
        final refreshed = await _repository.getFacultiesForUniversity(univ.id);
        if (!mounted) return;
        setState(() => _faculties = refreshed);
        await _onFacultySelected(dup.existingEntry as EducationFaculty);
      }
    }
  }

  Future<void> _handleAddNewDepartment() async {
    final univ = widget.selection.university;
    final fac = widget.selection.faculty;
    if (univ == null || fac == null) return;
    final isArabic = context.locale.languageCode == 'ar';

    final result = await AddEducationEntryDialog.show(
      context,
      entityType: AddEducationEntityType.department,
      parentContextLabel:
          '${univ.localizedName(isArabic)} • ${fac.localizedName(isArabic)}',
    );
    if (result == null || !mounted) return;

    try {
      final created = await _repository.addCustomDepartment(
        universityId: univ.id,
        facultyId: fac.id,
        nameEn: result.nameEn,
        nameAr: result.nameAr,
      );
      final refreshed = await _repository.getDepartmentsForFaculty(fac.id);
      if (!mounted) return;
      setState(() => _departments = refreshed);
      await _onDepartmentSelected(created);
    } on DuplicateEducationEntryException catch (dup) {
      if (!mounted) return;
      _showInfoSnackBar(LocaleKeys.eduDuplicateEntry.tr());
      if (dup.existingEntry is EducationDepartment) {
        final refreshed = await _repository.getDepartmentsForFaculty(fac.id);
        if (!mounted) return;
        setState(() => _departments = refreshed);
        await _onDepartmentSelected(dup.existingEntry as EducationDepartment);
      }
    }
  }

  void _showInfoSnackBar(String msg) {
    AppSnackBar.showInfo(context, msg);
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = context.locale.languageCode == 'ar';
    final sel = widget.selection;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.school_outlined,
              color: AppColors.primaryLight,
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              LocaleKeys.eduSectionTitle.tr(),
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          LocaleKeys.eduStatusLabel.tr(),
          style: TextStyle(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _StatusChip(
                label: LocaleKeys.eduStatusSchoolStudent.tr(),
                icon: Icons.backpack_outlined,
                selected: sel.status == EducationStatus.schoolStudent,
                onTap: () => _onStatusSelected(EducationStatus.schoolStudent),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatusChip(
                label: LocaleKeys.eduStatusUniversityStudent.tr(),
                icon: Icons.account_balance_outlined,
                selected: sel.status == EducationStatus.universityStudent,
                onTap: () =>
                    _onStatusSelected(EducationStatus.universityStudent),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatusChip(
                label: LocaleKeys.eduStatusGraduated.tr(),
                icon: Icons.workspace_premium_outlined,
                selected: sel.status == EducationStatus.graduated,
                onTap: () => _onStatusSelected(EducationStatus.graduated),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (sel.status == EducationStatus.schoolStudent)
          ..._buildSchoolFields(isArabic, sel)
        else
          ..._buildUniversityOrGraduatedFields(isArabic, sel),
      ],
    );
  }

  List<Widget> _buildSchoolFields(bool isArabic, EducationSelection sel) {
    final schoolItems = _schools.map((s) {
      return SearchableDropdownItem<EducationSchool>(
        value: s,
        primaryLabel: s.localizedName(isArabic),
        secondaryLabel: s.secondaryName(isArabic),
        searchText: '${s.nameEn} ${s.nameAr} ${s.governorate} ${s.category}',
        isPinned: s.isFixedTop,
        isPending: s.isPending,
      );
    }).toList();

    final gradeItems = _grades.map((g) {
      return SearchableDropdownItem<EducationGradeOption>(
        value: g,
        primaryLabel: g.localizedName(isArabic),
        searchText: '${g.nameEn} ${g.nameAr}',
      );
    }).toList();

    return [
      SearchableEducationField<EducationSchool>(
        label: LocaleKeys.eduSchoolLabel.tr(),
        hintText: LocaleKeys.eduSchoolHint.tr(),
        icon: Icons.apartment_rounded,
        selectedValue: sel.school,
        selectedDisplayText: sel.school?.localizedName(isArabic),
        selectedIsPending: sel.school?.isPending ?? false,
        items: schoolItems,
        isLoading: _loadingSchools,
        onSelected: _onSchoolSelected,
        onAddNew: _handleAddNewSchool,
        addNewLabel: LocaleKeys.eduAddNewSchool.tr(),
        errorText: widget.showValidationErrors && sel.school == null
            ? LocaleKeys.eduSelectSchoolRequired.tr()
            : null,
      ),
      if (sel.school != null)
        SearchableEducationField<EducationGradeOption>(
          label: LocaleKeys.eduGradeLabel.tr(),
          hintText: LocaleKeys.eduGradeHint.tr(),
          icon: Icons.grade_outlined,
          selectedValue: sel.grade,
          selectedDisplayText: sel.grade?.localizedName(isArabic),
          items: gradeItems,
          isLoading: _loadingGrades,
          searchable: gradeItems.length > 8,
          onSelected: (g) => widget.onChanged(sel.copyWith(grade: g)),
          errorText: widget.showValidationErrors && sel.grade == null
              ? LocaleKeys.eduSelectGradeRequired.tr()
              : null,
        ),
    ];
  }

  List<Widget> _buildUniversityOrGraduatedFields(
    bool isArabic,
    EducationSelection sel,
  ) {
    final universityItems = _universities.map((u) {
      return SearchableDropdownItem<EducationUniversity>(
        value: u,
        primaryLabel: u.localizedName(isArabic),
        secondaryLabel: u.secondaryName(isArabic),
        searchText: '${u.nameEn} ${u.nameAr} ${u.governorate} ${u.type}',
        isPending: u.isPending,
      );
    }).toList();

    final facultyItems = _faculties.map((f) {
      return SearchableDropdownItem<EducationFaculty>(
        value: f,
        primaryLabel: f.localizedName(isArabic),
        secondaryLabel: f.secondaryName(isArabic),
        searchText: '${f.nameEn} ${f.nameAr}',
        isPending: f.isPending,
      );
    }).toList();

    final departmentItems = _departments.map((d) {
      return SearchableDropdownItem<EducationDepartment>(
        value: d,
        primaryLabel: d.localizedName(isArabic),
        secondaryLabel: d.secondaryName(isArabic),
        searchText: '${d.nameEn} ${d.nameAr}',
        isPending: d.isPending,
      );
    }).toList();

    final yearItems = _academicYears.map((y) {
      return SearchableDropdownItem<EducationAcademicYearOption>(
        value: y,
        primaryLabel: y.localizedName(isArabic),
        searchText: '${y.nameEn} ${y.nameAr}',
      );
    }).toList();

    final gradYearItems = _graduationYears.map((yr) {
      return SearchableDropdownItem<int>(
        value: yr,
        primaryLabel: '$yr',
        searchText: '$yr',
      );
    }).toList();

    return [
      SearchableEducationField<EducationUniversity>(
        label: LocaleKeys.eduUniversityLabel.tr(),
        hintText: LocaleKeys.eduUniversityHint.tr(),
        icon: Icons.account_balance_rounded,
        selectedValue: sel.university,
        selectedDisplayText: sel.university?.localizedName(isArabic),
        selectedIsPending: sel.university?.isPending ?? false,
        items: universityItems,
        isLoading: _loadingUniversities,
        onSelected: _onUniversitySelected,
        onAddNew: _handleAddNewUniversity,
        addNewLabel: LocaleKeys.eduAddNewUniversity.tr(),
        errorText: widget.showValidationErrors && sel.university == null
            ? LocaleKeys.eduSelectUniversityRequired.tr()
            : null,
      ),
      if (sel.university != null)
        SearchableEducationField<EducationFaculty>(
          label: LocaleKeys.eduFacultyLabel.tr(),
          hintText: LocaleKeys.eduFacultyHint.tr(),
          icon: Icons.domain_outlined,
          selectedValue: sel.faculty,
          selectedDisplayText: sel.faculty?.localizedName(isArabic),
          selectedIsPending: sel.faculty?.isPending ?? false,
          items: facultyItems,
          isLoading: _loadingFaculties,
          onSelected: _onFacultySelected,
          onAddNew: _handleAddNewFaculty,
          addNewLabel: LocaleKeys.eduAddNewFaculty.tr(),
          errorText: widget.showValidationErrors && sel.faculty == null
              ? LocaleKeys.eduSelectFacultyRequired.tr()
              : null,
        ),
      if (sel.faculty != null)
        SearchableEducationField<EducationDepartment>(
          label: LocaleKeys.eduDepartmentLabel.tr(),
          hintText: LocaleKeys.eduDepartmentHint.tr(),
          icon: Icons.category_outlined,
          selectedValue: sel.department,
          selectedDisplayText: sel.department?.localizedName(isArabic),
          selectedIsPending: sel.department?.isPending ?? false,
          items: departmentItems,
          isLoading: _loadingDepartments,
          onSelected: _onDepartmentSelected,
          onAddNew: _handleAddNewDepartment,
          addNewLabel: LocaleKeys.eduAddNewDepartment.tr(),
          errorText: widget.showValidationErrors && sel.department == null
              ? LocaleKeys.eduSelectDepartmentRequired.tr()
              : null,
        ),
      if (sel.department != null &&
          sel.status == EducationStatus.universityStudent)
        SearchableEducationField<EducationAcademicYearOption>(
          label: LocaleKeys.eduAcademicYearLabel.tr(),
          hintText: LocaleKeys.eduAcademicYearHint.tr(),
          icon: Icons.calendar_today_outlined,
          selectedValue: sel.academicYear,
          selectedDisplayText: sel.academicYear?.localizedName(isArabic),
          items: yearItems,
          isLoading: _loadingAcademicYears,
          searchable: false,
          onSelected: (yr) => widget.onChanged(sel.copyWith(academicYear: yr)),
          errorText: widget.showValidationErrors && sel.academicYear == null
              ? LocaleKeys.eduSelectYearRequired.tr()
              : null,
        ),
      if (sel.department != null && sel.status == EducationStatus.graduated)
        SearchableEducationField<int>(
          label: LocaleKeys.eduGraduationYearLabel.tr(),
          hintText: LocaleKeys.eduGraduationYearHint.tr(),
          icon: Icons.event_available_outlined,
          selectedValue: sel.graduationYear,
          selectedDisplayText: sel.graduationYear != null
              ? '${sel.graduationYear}'
              : null,
          items: gradYearItems,
          searchable: true,
          onSelected: (yr) =>
              widget.onChanged(sel.copyWith(graduationYear: yr)),
          errorText: widget.showValidationErrors && sel.graduationYear == null
              ? LocaleKeys.eduSelectGradYearRequired.tr()
              : null,
        ),
    ];
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _StatusChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.22)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primaryLight : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected
                  ? AppColors.primaryLight
                  : AppColors.textSecondary,
            ),
            const SizedBox(height: 5),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
                fontSize: 11,
                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
