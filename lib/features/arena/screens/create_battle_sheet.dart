import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../../upload/data/models/generated_quiz_model.dart';
import '../../upload/data/models/quiz_config_model.dart';
import '../models/battle_models.dart';
import '../repository/arena_repository.dart';
import '../widgets/battle_form_fields.dart';
import 'battle_quiz_upload_screen.dart';

class CreateBattleSheet extends StatefulWidget {
  final List<ArenaPlayerModel> friends;
  final ArenaPlayerModel? preselectedFriend;

  const CreateBattleSheet({
    super.key,
    this.friends = const [],
    this.preselectedFriend,
  });

  @override
  State<CreateBattleSheet> createState() => _CreateBattleSheetState();
}

class _CreateBattleSheetState extends State<CreateBattleSheet> {
  static const List<String> _categories = [
    'Medicine',
    'Neuroscience',
    'Biochemistry',
    'Computer Science',
    'Mathematics',
    'General Knowledge',
  ];

  final TextEditingController _customCategoryCtrl = TextEditingController();
  String _selectedCategory = _categories.first;
  QuizDifficulty _difficulty = QuizDifficulty.medium;
  BattleScoringMode _scoringMode = BattleScoringMode.independent;
  int _questionCount = 5;
  int _timeLimitSeconds = 20;
  bool _isPrivate = false;
  ArenaPlayerModel? _invitedFriend;
  bool _isCreating = false;
  String? _error;
  GeneratedQuizModel? _customQuiz;
  bool _useCustomQuiz = false;

  @override
  void initState() {
    super.initState();
    _invitedFriend = widget.preselectedFriend;
    if (_invitedFriend != null) {
      _isPrivate = true;
    }
  }

  @override
  void dispose() {
    _customCategoryCtrl.dispose();
    super.dispose();
  }

  Future<void> _createBattle() async {
    final custom = _customCategoryCtrl.text.trim();
    final category = custom.isNotEmpty ? custom : _selectedCategory;

    setState(() {
      _isCreating = true;
      _error = null;
    });

    try {
      final BattleRoomModel room;
      if (_useCustomQuiz && _customQuiz != null) {
        room = await getIt<ArenaRepository>().createBattleRoomWithCustomQuiz(
          category: category,
          difficulty: _difficulty,
          questions: _customQuiz!.questions,
          questionCount: _questionCount,
          timeLimitSeconds: _timeLimitSeconds,
          isPrivate: _isPrivate,
          scoringMode: _scoringMode,
          invitedFriend: _invitedFriend,
        );
      } else {
        room = await getIt<ArenaRepository>().createBattleRoom(
          category: category,
          difficulty: _difficulty,
          questionCount: _questionCount,
          timeLimitSeconds: _timeLimitSeconds,
          isPrivate: _isPrivate,
          scoringMode: _scoringMode,
          invitedFriend: _invitedFriend,
        );
      }
      if (mounted) {
        Navigator.of(context).pop(room);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isCreating = false;
          _error = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  Future<void> _uploadCustomQuiz() async {
    final quiz = await Navigator.of(context).push<GeneratedQuizModel>(
      MaterialPageRoute<GeneratedQuizModel>(
        builder: (_) => const BattleQuizUploadScreen(),
      ),
    );
    if (quiz != null && mounted) {
      setState(() {
        _customQuiz = quiz;
        _useCustomQuiz = true;
        _selectedCategory = quiz.config.subjectTitle;
        _questionCount = quiz.questions.length.clamp(1, 20);
        _difficulty = quiz.config.difficulty;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final radius = AppConstants.innerCardRadius.r;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20.w,
            16.h,
            20.w,
            MediaQuery.of(context).viewInsets.bottom + 24.h,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---------------------------------------------------------------
              // Grab handle
              // ---------------------------------------------------------------
              Center(
                child: Container(
                  width: 44.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(99.r),
                  ),
                ),
              ),
              SizedBox(height: 18.h),

              // ---------------------------------------------------------------
              // Hero header
              // ---------------------------------------------------------------
              Row(
                children: [
                  Container(
                    width: 44.w,
                    height: 44.w,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primary, AppColors.secondary],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    child: Icon(
                      Icons.sports_esports_rounded,
                      color: Colors.white,
                      size: 22.sp,
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          LocaleKeys.createBattle.tr(),
                          style: textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            fontSize: 20.sp,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          LocaleKeys.createBattleSubtitle.tr(),
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textMuted,
                            fontSize: 12.sp,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20.h),

              // ---------------------------------------------------------------
              // Subject section
              // ---------------------------------------------------------------
              BattleSectionTitle(
                icon: Icons.category_rounded,
                label: LocaleKeys.selectSubject.tr(),
              ),
              SizedBox(height: 10.h),
              Wrap(
                spacing: 8.w,
                runSpacing: 8.h,
                children: _categories.map((cat) {
                  final selected = _selectedCategory == cat &&
                      _customCategoryCtrl.text.trim().isEmpty;
                  return ChoiceChip(
                    label: Text(cat),
                    selected: selected,
                    onSelected: (_) {
                      _customCategoryCtrl.clear();
                      setState(() => _selectedCategory = cat);
                    },
                    showCheckmark: false,
                    selectedColor: AppColors.primary.withValues(alpha: 0.18),
                    backgroundColor: AppColors.surfaceCard,
                    side: BorderSide(
                      color: selected
                          ? AppColors.primaryLight
                          : AppColors.border,
                      width: selected ? 1.2 : 1,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    labelStyle: TextStyle(
                      color: selected
                          ? AppColors.primaryLight
                          : AppColors.textSecondary,
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  );
                }).toList(),
              ),
              SizedBox(height: 10.h),
              TextField(
                controller: _customCategoryCtrl,
                onChanged: (_) => setState(() {}),
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textPrimary,
                  fontSize: 13.sp,
                ),
                decoration: InputDecoration(
                  hintText: LocaleKeys.customTopicHint.tr(),
                  hintStyle: textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                    fontSize: 12.sp,
                  ),
                  prefixIcon: Icon(
                    Icons.edit_rounded,
                    size: 18.sp,
                    color: AppColors.textMuted,
                  ),
                  filled: true,
                  fillColor: AppColors.surfaceCard,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 12.h,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(radius),
                    borderSide: BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(radius),
                    borderSide: BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(radius),
                    borderSide: const BorderSide(
                      color: AppColors.primaryLight,
                      width: 1.4,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 18.h),

              // ---------------------------------------------------------------
              // Custom quiz upload card
              // ---------------------------------------------------------------
              Container(
                padding: EdgeInsets.all(14.w),
                decoration: BoxDecoration(
                  color: _useCustomQuiz
                      ? AppColors.primary.withValues(alpha: 0.12)
                      : AppColors.surfaceCard,
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(
                    color: _useCustomQuiz
                        ? AppColors.primaryLight.withValues(alpha: 0.55)
                        : AppColors.border,
                    width: _useCustomQuiz ? 1.2 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(8.w),
                          decoration: BoxDecoration(
                            color: _useCustomQuiz
                                ? AppColors.primary.withValues(alpha: 0.2)
                                : AppColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          child: Icon(
                            Icons.upload_file_rounded,
                            size: 18.sp,
                            color: _useCustomQuiz
                                ? AppColors.primaryLight
                                : AppColors.textSecondary,
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                LocaleKeys.customQuizUpload.tr(),
                                style: textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                  fontSize: 14.sp,
                                ),
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                _useCustomQuiz && _customQuiz != null
                                    ? LocaleKeys.quizLoaded.tr(
                                        namedArgs: {
                                          'count':
                                              '${_customQuiz!.questions.length}',
                                        },
                                      )
                                    : LocaleKeys.uploadQuizHint.tr(),
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                  fontSize: 11.sp,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _useCustomQuiz,
                          onChanged: (value) {
                            setState(() {
                              _useCustomQuiz = value;
                              if (!value) {
                                _customQuiz = null;
                              }
                            });
                          },
                        ),
                      ],
                    ),
                    if (_useCustomQuiz) ...[
                      SizedBox(height: 12.h),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _uploadCustomQuiz,
                          icon: Icon(Icons.upload_rounded, size: 18.sp),
                          label: Text(
                            _customQuiz != null
                                ? LocaleKeys.changeQuiz.tr()
                                : LocaleKeys.uploadGenerateQuiz.tr(),
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: EdgeInsets.symmetric(vertical: 12.h),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(height: 18.h),

              // ---------------------------------------------------------------
              // Difficulty section
              // ---------------------------------------------------------------
              BattleSectionTitle(
                icon: Icons.tune_rounded,
                label: LocaleKeys.selectDifficulty.tr(),
                muted: _useCustomQuiz,
              ),
              SizedBox(height: 10.h),
              Row(
                children: QuizDifficulty.values.map((diff) {
                  final selected = _difficulty == diff;
                  final label = switch (diff) {
                    QuizDifficulty.easy => LocaleKeys.easyTier.tr(),
                    QuizDifficulty.medium => LocaleKeys.mediumTier.tr(),
                    QuizDifficulty.hard => LocaleKeys.hardTier.tr(),
                  };
                  final color = switch (diff) {
                    QuizDifficulty.easy => AppColors.success,
                    QuizDifficulty.medium => AppColors.tertiary,
                    QuizDifficulty.hard => AppColors.error,
                  };
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 3.w),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOut,
                        decoration: BoxDecoration(
                          color: selected
                              ? color.withValues(alpha: 0.16)
                              : AppColors.surfaceCard,
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(
                            color: selected
                                ? color.withValues(alpha: 0.6)
                                : AppColors.border,
                            width: selected ? 1.3 : 1,
                          ),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12.r),
                            onTap: _useCustomQuiz
                                ? null
                                : () => setState(() => _difficulty = diff),
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 12.h),
                              child: Column(
                                children: [
                                  Icon(
                                    diff == QuizDifficulty.easy
                                        ? Icons.sentiment_satisfied_rounded
                                        : diff == QuizDifficulty.medium
                                        ? Icons.sentiment_neutral_rounded
                                        : Icons.local_fire_department_rounded,
                                    size: 18.sp,
                                    color: selected
                                        ? color
                                        : AppColors.textMuted,
                                  ),
                                  SizedBox(height: 4.h),
                                  Text(
                                    label,
                                    style: TextStyle(
                                      fontSize: 12.sp,
                                      fontWeight: FontWeight.w700,
                                      color: selected
                                          ? color
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              SizedBox(height: 18.h),

              // ---------------------------------------------------------------
              // Scoring mode
              // ---------------------------------------------------------------
              BattleSectionTitle(
                icon: Icons.scoreboard_outlined,
                label: LocaleKeys.scoringLabel.tr(),
              ),
              SizedBox(height: 10.h),
              Row(
                children: BattleScoringMode.values.map((mode) {
                  final selected = _scoringMode == mode;
                  final color = mode == BattleScoringMode.steal
                      ? AppColors.tertiary
                      : AppColors.primaryLight;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 3.w),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOut,
                        decoration: BoxDecoration(
                          color: selected
                              ? color.withValues(alpha: 0.14)
                              : AppColors.surfaceCard,
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(
                            color: selected
                                ? color.withValues(alpha: 0.6)
                                : AppColors.border,
                            width: selected ? 1.3 : 1,
                          ),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12.r),
                            onTap: () =>
                                setState(() => _scoringMode = mode),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 8.w,
                                vertical: 12.h,
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    mode == BattleScoringMode.steal
                                        ? Icons.swap_horiz_rounded
                                        : Icons.people_alt_rounded,
                                    size: 20.sp,
                                    color: selected
                                        ? color
                                        : AppColors.textMuted,
                                  ),
                                  SizedBox(height: 6.h),
                                  Text(
                                    mode.label,
                                    style: TextStyle(
                                      fontSize: 12.sp,
                                      fontWeight: FontWeight.w700,
                                      color: selected
                                          ? color
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                  SizedBox(height: 4.h),
                                  Text(
                                    mode == BattleScoringMode.steal
                                        ? LocaleKeys.scoringStealDesc.tr()
                                        : LocaleKeys
                                            .scoringIndependentDesc.tr(),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 9.5.sp,
                                      height: 1.3,
                                      color: selected
                                          ? AppColors.textSecondary
                                          : AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              SizedBox(height: 18.h),

              // ---------------------------------------------------------------
              // Questions + Timer
              // ---------------------------------------------------------------
              Row(
                children: [
                  Expanded(
                    child: BattleDropdownField<int>(
                      label: LocaleKeys.questionsLabel.tr(),
                      icon: Icons.help_outline_rounded,
                      value: _questionCount,
                      enabled: !_useCustomQuiz,
                      items: const [5, 8, 10]
                          .map((c) => DropdownMenuItem(
                        value: c,
                        child: Text(
                          LocaleKeys.questionsShort.tr(
                            namedArgs: {'count': '$c'},
                          ),
                        ),
                      ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _questionCount = v);
                      },
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: BattleDropdownField<int>(
                      label: LocaleKeys.timerPerQLabel.tr(),
                      icon: Icons.timer_outlined,
                      value: _timeLimitSeconds,
                      enabled: true,
                      items: const [15, 20, 30]
                          .map((s) => DropdownMenuItem(
                        value: s,
                        child: Text('${s}s'),
                      ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _timeLimitSeconds = v);
                      },
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16.h),

              // ---------------------------------------------------------------
              // Private battle
              // ---------------------------------------------------------------
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(color: AppColors.border),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.symmetric(horizontal: 14.w),
                    secondary: Icon(
                      _isPrivate
                          ? Icons.lock_rounded
                          : Icons.lock_open_rounded,
                      size: 20.sp,
                      color: _isPrivate
                          ? AppColors.primaryLight
                          : AppColors.textSecondary,
                    ),
                    title: Text(
                      LocaleKeys.privateBattle.tr(),
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        fontSize: 14.sp,
                      ),
                    ),
                    subtitle: Text(
                      LocaleKeys.privateBattleDesc.tr(),
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 11.sp,
                      ),
                    ),
                    value: _isPrivate,
                    onChanged: (val) => setState(() => _isPrivate = val),
                  ),
                ),
              ),
              SizedBox(height: 12.h),

              // ---------------------------------------------------------------
              // Invite friend
              // ---------------------------------------------------------------
              if (widget.friends.isNotEmpty) ...[
                BattleDropdownField<ArenaPlayerModel?>(
                  label:
                      '${LocaleKeys.inviteFriend.tr()} ${LocaleKeys.optionalSuffix.tr()}',
                  icon: Icons.person_add_alt_1_rounded,
                  value: _invitedFriend,
                  enabled: true,
                  items: [
                    DropdownMenuItem<ArenaPlayerModel?>(
                      value: null,
                      child: Text(
                        LocaleKeys.anyoneWithCode.tr(),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ...widget.friends.map(
                      (f) => DropdownMenuItem<ArenaPlayerModel?>(
                        value: f,
                        child: Text(
                          '${f.displayName} (@${f.username})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (v) => setState(() => _invitedFriend = v),
                ),
                SizedBox(height: 14.h),
              ],

              // ---------------------------------------------------------------
              // Error
              // ---------------------------------------------------------------
              if (_error != null) ...[
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10.r),
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 16.sp,
                        color: AppColors.error,
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Text(
                          _error!,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.error,
                            fontSize: 12.sp,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 12.h),
              ],

              // ---------------------------------------------------------------
              // Create button
              // ---------------------------------------------------------------
              SizedBox(
                width: double.infinity,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14.r),
                    boxShadow: _isCreating
                        ? null
                        : [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: _isCreating ? null : _createBattle,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor:
                      AppColors.primary.withValues(alpha: 0.5),
                      elevation: 0,
                      padding: EdgeInsets.symmetric(vertical: 15.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                    ),
                    child: _isCreating
                        ? SizedBox(
                      width: 20.w,
                      height: 20.w,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.bolt_rounded, size: 18.sp),
                        SizedBox(width: 6.w),
                        Text(
                          LocaleKeys.createBattle.tr(),
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

