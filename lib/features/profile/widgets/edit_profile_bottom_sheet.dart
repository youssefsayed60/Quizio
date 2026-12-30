import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../data/services/profile_photo_service.dart';
import '../models/user_profile_model.dart';
import 'profile_avatar_image.dart';

class EditProfileBottomSheet extends StatefulWidget {
  final UserProfileModel profile;
  final Future<void> Function({
    required String displayName,
    required String username,
    required String academicTrack,
    ProfileEducation? education,
    required String bio,
    String? photoDataUrl,
    bool clearPhotoUrl,
  })
  onSave;

  const EditProfileBottomSheet({
    super.key,
    required this.profile,
    required this.onSave,
  });

  static Future<void> show(
    BuildContext context, {
    required UserProfileModel profile,
    required Future<void> Function({
      required String displayName,
      required String username,
      required String academicTrack,
      ProfileEducation? education,
      required String bio,
      String? photoDataUrl,
      bool clearPhotoUrl,
    })
    onSave,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          EditProfileBottomSheet(profile: profile, onSave: onSave),
    );
  }

  @override
  State<EditProfileBottomSheet> createState() => _EditProfileBottomSheetState();
}

class _EditProfileBottomSheetState extends State<EditProfileBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _usernameController;
  late final TextEditingController _trackController;
  late final TextEditingController _schoolController;
  late final TextEditingController _schoolDomainController;
  late final TextEditingController _gradeController;
  late final TextEditingController _universityController;
  late final TextEditingController _facultyController;
  late final TextEditingController _departmentController;
  late final TextEditingController _yearController;
  late final TextEditingController _graduationYearController;
  late final String _preservedBio;
  bool _isSaving = false;
  bool _isPickingPhoto = false;
  String? _errorMessage;
  String? _selectedPhotoDataUrl;
  bool _photoRemoved = false;
  final ProfilePhotoService _photoService = ProfilePhotoService();

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    _nameController = TextEditingController(text: profile.displayName);
    _usernameController = TextEditingController(text: profile.username);
    final trackText = profile.academicTrackKey != null
        ? profile.academicTrackKey!.tr()
        : profile.academicTrack;
    _trackController = TextEditingController(text: trackText);
    final edu = profile.education;
    _schoolController = TextEditingController(text: edu.school);
    _schoolDomainController = TextEditingController(text: edu.schoolDomain);
    _gradeController = TextEditingController(text: edu.grade);
    _universityController = TextEditingController(text: edu.university);
    _facultyController = TextEditingController(text: edu.faculty);
    _departmentController = TextEditingController(text: edu.department);
    _yearController = TextEditingController(text: edu.year);
    _graduationYearController = TextEditingController(
      text: edu.graduationYear?.toString() ?? '',
    );
    final bioText = profile.bioKey != null ? profile.bioKey!.tr() : profile.bio;
    _preservedBio = bioText;
  }

  /// Structured fields are only available for accounts that have an
  /// education status; legacy profiles fall back to the single track field.
  bool get _useStructuredEducation => widget.profile.education.status.isNotEmpty;

  String? get _previewPhotoUrl {
    if (_selectedPhotoDataUrl != null) return _selectedPhotoDataUrl;
    if (_photoRemoved) return null;
    return widget.profile.photoUrl;
  }

  bool get _hasPhoto => _previewPhotoUrl?.trim().isNotEmpty == true;

  void _showPhotoSourceDialog() {
    AppDialogs.showOptions<String>(
      context,
      title: LocaleKeys.choosePhotoSource.tr(),
      icon: Icons.photo_library_outlined,
      options: [
        AppDialogOption(
          value: 'gallery',
          label: LocaleKeys.photoFromGallery.tr(),
          icon: Icons.photo_library_outlined,
        ),
        AppDialogOption(
          value: 'camera',
          label: LocaleKeys.photoFromCamera.tr(),
          icon: Icons.photo_camera_outlined,
        ),
      ],
    ).then((source) {
      if (!mounted) return;
      if (source == 'gallery') {
        _pickPhoto(_photoService.pickFromGallery);
      } else if (source == 'camera') {
        _pickPhoto(_photoService.pickFromCamera);
      }
    });
  }

  Future<void> _pickPhoto(Future<String?> Function() picker) async {
    setState(() {
      _isPickingPhoto = true;
      _errorMessage = null;
    });

    try {
      final dataUrl = await picker();
      if (dataUrl != null && mounted) {
        setState(() {
          _selectedPhotoDataUrl = dataUrl;
          _photoRemoved = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceAll('Exception: ', '');
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isPickingPhoto = false);
      }
    }
  }

  void _removeProfilePhoto() {
    setState(() {
      _selectedPhotoDataUrl = null;
      _photoRemoved = true;
      _errorMessage = null;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _trackController.dispose();
    _schoolController.dispose();
    _schoolDomainController.dispose();
    _gradeController.dispose();
    _universityController.dispose();
    _facultyController.dispose();
    _departmentController.dispose();
    _yearController.dispose();
    _graduationYearController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    ProfileEducation? education;
    var academicTrack = _trackController.text.trim();

    if (_useStructuredEducation) {
      final gradYear = int.tryParse(_graduationYearController.text.trim());
      final nextSchool = _schoolController.text.trim();
      final prevSchool = widget.profile.education.school.trim();
      final edu = ProfileEducation(
        status: widget.profile.education.status,
        schoolId: nextSchool == prevSchool
            ? widget.profile.education.schoolId
            : '',
        school: nextSchool,
        schoolDomain: _schoolDomainController.text.trim(),
        grade: _gradeController.text.trim(),
        university: _universityController.text.trim(),
        faculty: _facultyController.text.trim(),
        department: _departmentController.text.trim(),
        year: _yearController.text.trim(),
        graduationYear: gradYear,
      );
      academicTrack = _buildAcademicTrack(edu);
      education = edu;
    }

    try {
      await widget.onSave(
        displayName: _nameController.text.trim(),
        username: _usernameController.text.trim(),
        academicTrack: academicTrack,
        education: education,
        bio: _preservedBio,
        photoDataUrl: _selectedPhotoDataUrl,
        clearPhotoUrl: _photoRemoved && _selectedPhotoDataUrl == null,
      );
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorMessage = e.toString().replaceAll('Exception: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 20.h,
        left: 20.w,
        right: 20.w,
        top: 12.h,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              ),
              SizedBox(height: 16.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    LocaleKeys.editProfile.tr(),
                    style: textTheme.titleLarge?.copyWith(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close_rounded,
                      color: AppColors.textMuted,
                      size: 20.sp,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              if (_errorMessage != null) ...[
                SizedBox(height: 8.h),
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(10.w),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8.r),
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.error,
                      fontSize: 12.sp,
                    ),
                  ),
                ),
              ],
              SizedBox(height: 16.h),
              _buildPhotoSection(),
              SizedBox(height: 18.h),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildTextField(
                      label: LocaleKeys.displayNameLabel.tr(),
                      controller: _nameController,
                      icon: Icons.person_outline_rounded,
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Please enter a display name';
                        }
                        return null;
                      },
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: _buildTextField(
                      label: LocaleKeys.usernameLabel.tr(),
                      controller: _usernameController,
                      icon: Icons.alternate_email_rounded,
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Please enter a username';
                        }
                        if (val.trim().length < 3) {
                          return 'Username must be at least 3 characters';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              SizedBox(height: 14.h),
              _buildEducationFields(),
              SizedBox(height: 24.h),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 13.h),
                        side: BorderSide(
                          color: AppColors.border.withValues(alpha: 0.8),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                      onPressed: _isSaving
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: Text(
                        LocaleKeys.cancel.tr(),
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: EdgeInsets.symmetric(vertical: 13.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                      onPressed: _isSaving ? null : _handleSave,
                      child: _isSaving
                          ? SizedBox(
                              width: 20.w,
                              height: 20.w,
                              child: const CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              LocaleKeys.saveChanges.tr(),
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoSection() {
    return Center(
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 84.w,
                height: 84.w,
                padding: EdgeInsets.all(2.5),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [AppColors.primaryLight, AppColors.secondary],
                  ),
                ),
                child: ClipOval(
                  child: ProfileAvatarImage(
                    photoUrl: _previewPhotoUrl,
                    fallback: Container(
                      color: AppColors.surface,
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.person_outline_rounded,
                        size: 34.sp,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: -2.h,
                right: -2.w,
                child: InkWell(
                  onTap: _isPickingPhoto ? null : _showPhotoSourceDialog,
                  borderRadius: BorderRadius.circular(20.r),
                  child: Container(
                    width: 28.w,
                    height: 28.w,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.surfaceCard,
                        width: 2,
                      ),
                    ),
                    child: _isPickingPhoto
                        ? SizedBox(
                            width: 14.sp,
                            height: 14.sp,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            Icons.photo_camera_rounded,
                            size: 15.sp,
                            color: Colors.white,
                          ),
                  ),
                ),
              ),
            ],
          ),
          if (_hasPhoto) ...[
            SizedBox(height: 8.h),
            TextButton.icon(
              onPressed: _removeProfilePhoto,
              icon: Icon(
                Icons.delete_outline_rounded,
                size: 16.sp,
                color: AppColors.error,
              ),
              label: Text(
                LocaleKeys.removePhoto.tr(),
                style: TextStyle(
                  color: AppColors.error,
                  fontSize: 12.5.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _buildAcademicTrack(ProfileEducation edu) {
    final List<String> parts;
    switch (edu.status) {
      case 'school_student':
        parts = [edu.school, edu.grade];
      case 'university_student':
        parts = [edu.university, edu.faculty, edu.department, edu.year];
      case 'graduated':
        parts = [
          edu.university,
          edu.faculty,
          edu.department,
          if (edu.graduationYear != null) '${edu.graduationYear}',
        ];
      default:
        parts = [edu.university, edu.faculty, edu.department, edu.year];
    }
    return parts.where((e) => e.isNotEmpty).join(' • ');
  }

  Widget _buildEducationFields() {
    if (!_useStructuredEducation) {
      return _buildTextField(
        label: LocaleKeys.academicTrackLabel.tr(),
        controller: _trackController,
        icon: Icons.school_outlined,
      );
    }

    switch (widget.profile.education.status) {
      case 'school_student':
        return Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildTextField(
                    label: LocaleKeys.eduSchoolLabel.tr(),
                    controller: _schoolController,
                    icon: Icons.school_outlined,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: _buildTextField(
                    label: LocaleKeys.eduGradeLabel.tr(),
                    controller: _gradeController,
                    icon: Icons.class_outlined,
                  ),
                ),
              ],
            ),
            SizedBox(height: 14.h),
            _buildTextField(
              label: LocaleKeys.eduSchoolDomainLabel.tr(),
              hintText: LocaleKeys.eduSchoolDomainHint.tr(),
              controller: _schoolDomainController,
              icon: Icons.hub_outlined,
            ),
          ],
        );
      case 'university_student':
        return Column(
          children: [
            _buildTextField(
              label: LocaleKeys.eduUniversityLabel.tr(),
              controller: _universityController,
              icon: Icons.account_balance_outlined,
            ),
            SizedBox(height: 14.h),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildTextField(
                    label: LocaleKeys.eduFacultyLabel.tr(),
                    controller: _facultyController,
                    icon: Icons.domain_outlined,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: _buildTextField(
                    label: LocaleKeys.eduDepartmentLabel.tr(),
                    controller: _departmentController,
                    icon: Icons.menu_book_outlined,
                  ),
                ),
              ],
            ),
            SizedBox(height: 14.h),
            _buildTextField(
              label: LocaleKeys.eduAcademicYearLabel.tr(),
              controller: _yearController,
              icon: Icons.event_outlined,
            ),
          ],
        );
      case 'graduated':
        return Column(
          children: [
            _buildTextField(
              label: LocaleKeys.eduUniversityLabel.tr(),
              controller: _universityController,
              icon: Icons.account_balance_outlined,
            ),
            SizedBox(height: 14.h),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildTextField(
                    label: LocaleKeys.eduFacultyLabel.tr(),
                    controller: _facultyController,
                    icon: Icons.domain_outlined,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: _buildTextField(
                    label: LocaleKeys.eduDepartmentLabel.tr(),
                    controller: _departmentController,
                    icon: Icons.menu_book_outlined,
                  ),
                ),
              ],
            ),
            SizedBox(height: 14.h),
            _buildTextField(
              label: LocaleKeys.eduGraduationYearLabel.tr(),
              controller: _graduationYearController,
              icon: Icons.workspace_premium_outlined,
              keyboardType: TextInputType.number,
            ),
          ],
        );
      default:
        return _buildTextField(
          label: LocaleKeys.academicTrackLabel.tr(),
          controller: _trackController,
          icon: Icons.school_outlined,
        );
    }
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    String? hintText,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.labelMedium?.copyWith(
            fontSize: 12.5.sp,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        SizedBox(height: 6.h),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          validator: validator,
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.textPrimary,
            fontSize: 14.sp,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: textTheme.bodySmall?.copyWith(
              color: AppColors.textMuted,
              fontSize: 12.5.sp,
            ),
            prefixIcon: Icon(icon, size: 18.sp, color: AppColors.textMuted),
            contentPadding: EdgeInsets.symmetric(
              horizontal: 14.w,
              vertical: 12.h,
            ),
            filled: true,
            fillColor: AppColors.background.withValues(alpha: 0.6),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: BorderSide(
                color: AppColors.border.withValues(alpha: 0.6),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: BorderSide(
                color: AppColors.border.withValues(alpha: 0.6),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: const BorderSide(color: AppColors.primaryLight),
            ),
          ),
        ),
      ],
    );
  }
}
